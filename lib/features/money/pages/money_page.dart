import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_planner/features/money/money_context.dart';
import 'package:couple_planner/features/money/models/money_category.dart';
import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/money_person.dart';
import 'package:couple_planner/features/money/pages/add_expense_page.dart';
import 'package:couple_planner/features/money/pages/entry_detail_page.dart';
import 'package:couple_planner/features/money/pages/money_people_page.dart';
import 'package:couple_planner/features/money/pages/settle_up_page.dart';
import 'package:couple_planner/features/money/services/balance_engine.dart';
import 'package:couple_planner/features/money/services/money_format.dart';
import 'package:couple_planner/features/money/services/money_repository.dart';
import 'package:couple_planner/features/money/widgets/money_ui.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/widgets/readable_width.dart';
import 'package:couple_planner/core/language.dart';

/// The Money tab: a summary of where everyone stands, plus the group's
/// activity. Every other money screen is pushed from here.
///
/// All the state for the feature is assembled in this one place — the entries,
/// the people, the resolved balances — and handed down as a [MoneyContext], so
/// there is exactly one ledger in the app at a time.
class MoneyPage extends StatefulWidget {
  const MoneyPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  late final MoneyRepository _repo = MoneyRepository(widget.groupId);

  StreamSubscription<({List<MoneyEntry> entries, bool fromCache})>? _entriesSub;
  StreamSubscription<List<MoneyPerson>>? _peopleSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _groupSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _membersSub;

  List<MoneyEntry> _entries = const [];
  bool _entriesFromCache = true;

  /// Everything added up to here added up to zero for everyone, so only the
  /// entries after it are loaded. Null until the group has settled once.
  Timestamp? _settledAt;
  bool _groupLoaded = false;

  /// The checkpoint [_entries] were loaded after. It trails [_settledAt] for a
  /// moment whenever the checkpoint moves, and everything that combines the
  /// entries with the settled past goes by this one, so the two never overlap
  /// or leave a gap.
  Timestamp? _entriesFrom;
  bool _savingCheckpoint = false;

  /// The settled past, loaded only when somebody asks to see it.
  List<MoneyEntry>? _settledEntries;
  bool _loadingSettled = false;
  List<MoneyPerson> _people = const [];
  List<String> _memberUids = const [];
  Set<String> _hiddenMembers = const {};
  Map<String, String> _usernames = const {};
  String _currency = 'EUR';
  bool _isAdmin = false;
  bool _membersCanEditExpenses = true;

  bool _entriesReady = false;
  bool _membersReady = false;

  /// Group ids for which this user dismissed the "are you one of these people?"
  /// banner. Per device, same idea as the recipe feature's local settings.
  bool _claimDismissed = false;

  String get _uid => auth.currentUser?.uid ?? '';

  String get _claimPrefKey => 'money_claim_dismissed_${widget.groupId}';

  @override
  void initState() {
    super.initState();
    _loadPrefs();

    _peopleSub = _repo.watchPeople().listen((people) {
      if (!mounted) return;
      setState(() => _people = people);
    }, onError: (Object e) => debugPrint('money people: $e'));

    _groupSub = _repo.watchGroup().listen((doc) {
      if (!mounted) return;
      final data = doc.data();
      final currency = data?['currency'];
      final settledAt = MoneyRepository.settledAtOf(data);
      setState(() {
        if (currency is String && currency.isNotEmpty) _currency = currency;
        _hiddenMembers = MoneyRepository.hiddenMembersOf(data);
        _membersCanEditExpenses = data?['membersCanEditExpenses'] as bool? ?? true;
      });
      // The entries are read from the checkpoint on, so they wait for the
      // group doc and start over whenever the checkpoint moves.
      if (!_groupLoaded || settledAt != _settledAt) {
        _groupLoaded = true;
        _settledAt = settledAt;
        _listenToEntries();
      }
    }, onError: (Object e) => debugPrint('money group: $e'));

    _membersSub = _repo.watchMembers().listen((snap) async {
      final uids = <String>[];
      var admin = false;
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['status'] == 'left') continue;
        if (data['role'] == 'recipe_viewer') continue;
        uids.add(doc.id);
        if (doc.id == _uid && data['role'] == 'admin') admin = true;
      }
      final missing = uids.where((u) => !_usernames.containsKey(u));
      final names = missing.isEmpty
          ? const <String, String>{}
          : await _repo.loadUsernames(missing);
      if (!mounted) return;
      setState(() {
        _memberUids = uids;
        _isAdmin = admin;
        _usernames = {..._usernames, ...names};
        _membersReady = true;
      });
      _maybeSaveCheckpoint();
    }, onError: (Object e) => debugPrint('money members: $e'));
  }

  void _listenToEntries() {
    _entriesSub?.cancel();
    final from = _settledAt;
    _entriesSub = _repo.watchEntries(settledAt: from).listen((snap) {
      if (!mounted) return;
      setState(() {
        if (from != _entriesFrom) _settledEntries = null;
        _entriesFrom = from;
        _entries = snap.entries;
        _entriesFromCache = snap.fromCache;
        _entriesReady = true;
      });
      _maybeSaveCheckpoint();
    }, onError: (Object e) => debugPrint('money entries: $e'));
  }

  /// Moves the checkpoint up once everyone is settled, so the next load starts
  /// after everything that is already paid off.
  ///
  /// Only from a list the server confirmed, and only once the newest entry is
  /// a few minutes old (the rules insist on that too): an entry saved at the
  /// same moment on another phone must already be in the list, or it would end
  /// up behind the checkpoint without being counted.
  ///
  /// This is only the cheap first look. The repository reads everything again
  /// in a transaction before it writes, so a change that lands meanwhile on
  /// another phone cannot slip under the checkpoint.
  void _maybeSaveCheckpoint() {
    if (!_entriesReady || !_membersReady || _entriesFromCache || _entries.isEmpty) return;
    if (_entriesFrom != _settledAt || _savingCheckpoint) return;
    final ctx = _ctx;
    if (!ctx.ledger.isSettled || ctx.ledger.invalid.isNotEmpty) return;
    DateTime? newest;
    for (final entry in _entries) {
      final created = entry.createdAt;
      if (created == null) return;
      if (newest == null || created.isAfter(newest)) newest = created;
    }
    if (newest == null || DateTime.now().difference(newest) < const Duration(minutes: 10)) return;
    _savingCheckpoint = true;
    _repo
        .moveCheckpointIfSettled(
          from: _entriesFrom,
          entryIds: [for (final entry in _entries) entry.id],
          personIds: [for (final person in _people) person.id],
        )
        .catchError((Object e) => debugPrint('money checkpoint: $e'))
        .whenComplete(() => _savingCheckpoint = false);
  }

  Future<void> _showSettledEntries() async {
    final settledAt = _entriesFrom;
    if (settledAt == null || _loadingSettled) return;
    setState(() => _loadingSettled = true);
    try {
      final entries = await _repo.loadSettledEntries(settledAt);
      if (mounted && settledAt == _entriesFrom) setState(() => _settledEntries = entries);
    } catch (e) {
      debugPrint('money settled entries: $e');
    } finally {
      if (mounted) setState(() => _loadingSettled = false);
    }
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _claimDismissed = prefs.getBool(_claimPrefKey) ?? false);
  }

  @override
  void dispose() {
    _entriesSub?.cancel();
    _peopleSub?.cancel();
    _groupSub?.cancel();
    _membersSub?.cancel();
    super.dispose();
  }

  // ── derived state ─────────────────────────────────────────────────────────

  MoneyContext get _ctx {
    final directory = MoneyDirectory(
      myUid: _uid,
      memberUids: _memberUids,
      hiddenMembers: _hiddenMembers,
      people: _people,
      usernames: _usernames,
    );
    return MoneyContext(
      repo: _repo,
      format: MoneyFormat(_currency),
      directory: directory,
      entries: _entries,
      ledger: buildLedger(_entries, directory.resolve),
      isAdmin: _isAdmin,
      membersCanEditExpenses: _membersCanEditExpenses,
      settledAt: _entriesFrom,
    );
  }

  // ── actions ───────────────────────────────────────────────────────────────

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _dismissClaim() async {
    setState(() => _claimDismissed = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claimPrefKey, true);
  }

  Future<void> _claim(MoneyPerson person) async {
    try {
      await _repo.setPersonClaim(person.id, _uid);
      await _dismissClaim();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneyClaimLinked(person.name))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneyClaimFailed)),
      );
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (!_entriesReady || !_membersReady) {
      return const Center(child: CircularProgressIndicator());
    }

    final ctx = _ctx;
    final claimable = _claimDismissed ? const <MoneyPerson>[] : ctx.directory.claimable;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(AddExpensePage(ctx: ctx)),
        icon: const Icon(Icons.add),
        label: Text(l10n.moneyAddExpenseButton),
      ),
      body: ReadableWidth(child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          if (claimable.isNotEmpty) _claimBanner(claimable),
          if (ctx.ledger.invalid.isNotEmpty) _invalidBanner(ctx),
          _summaryCard(ctx),
          ..._activity(ctx),
        ],
      )),
    );
  }

  // ── banners ───────────────────────────────────────────────────────────────

  Widget _claimBanner(List<MoneyPerson> claimable) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.moneyClaimQuestion,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              l10n.moneyClaimExplanation,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final person in claimable)
                  ActionChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text(l10n.moneyClaimIAm(person.name)),
                    onPressed: () => _claim(person),
                  ),
                TextButton(
                  onPressed: _dismissClaim,
                  child: Text(l10n.moneyClaimNone),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _invalidBanner(MoneyContext ctx) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      color: scheme.errorContainer,
      child: ListTile(
        leading: Icon(Icons.warning_amber_outlined, color: scheme.onErrorContainer),
        title: Text(
          l10n.moneyInvalidEntries(ctx.ledger.invalid.length),
          style: TextStyle(color: scheme.onErrorContainer),
        ),
        subtitle: Text(
          l10n.moneyInvalidEntriesHint,
          style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
        ),
        onTap: () => _open(EntryDetailPage(ctx: ctx, entry: ctx.ledger.invalid.first)),
      ),
    );
  }

  // ── summary ───────────────────────────────────────────────────────────────

  Widget _summaryCard(MoneyContext ctx) {
    final scheme = Theme.of(context).colorScheme;
    final net = ctx.myNet;
    final settled = ctx.ledger.isSettled;

    final String headline;
    final Color color;
    if (settled || net == 0) {
      headline = settled ? l10n.moneyEveryoneSettled : l10n.moneyYouSettled;
      color = scheme.onSurface;
    } else if (net > 0) {
      headline = l10n.moneyYouAreOwed(ctx.format.formatAbs(net));
      color = Colors.green.shade700;
    } else {
      headline = l10n.moneyYouOwe(ctx.format.formatAbs(net));
      color = scheme.error;
    }

    // The card is the way into settle-up: the balances used to sit on this
    // screen, and now they live on that page together with the plan for
    // clearing them. Managing people is a different kind of action, so its
    // button sits outside the card rather than on top of the tap target.
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                onTap: () => _open(SettleUpPage(ctx: ctx)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(color: color, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.handshake_outlined,
                              size: 16, color: scheme.outline),
                          const SizedBox(width: 6),
                          Text(
                            settled ? l10n.moneyBalancesAndPayments : l10n.moneySettleUp,
                            style: TextStyle(fontSize: 13, color: scheme.outline),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right,
                              size: 18, color: scheme.outline),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.manage_accounts_outlined),
            tooltip: l10n.moneyPeople,
            onPressed: () => _open(MoneyPeoplePage(ctx: ctx)),
          ),
        ],
      ),
    );
  }

  // ── activity ──────────────────────────────────────────────────────────────

  List<Widget> _activity(MoneyContext ctx) {
    final settledAt = ctx.settledAt;
    if (ctx.entries.isEmpty && settledAt == null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Column(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 40),
              const SizedBox(height: 12),
              Text(
                l10n.moneyEmpty,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ];
    }

    final scheme = Theme.of(context).colorScheme;
    final widgets = <Widget>[];

    // A header per day rather than per month: the day label already names the
    // month (and the year, once it is not this one), so a month header on top
    // of it would say the same thing twice. Naming the day here is also what
    // lets every row drop the date from its subtitle.
    void addDays(List<MoneyEntry> entries) {
      DateTime? lastDay;
      for (final entry in entries) {
        final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
        if (day != lastDay) {
          lastDay = day;
          widgets.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              moneyDateLabel(entry.date),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.outline),
            ),
          ));
        }
        widgets.add(_entryTile(ctx, entry));
      }
    }

    addDays(ctx.entries);

    // Everything up to the last time the group was all square. It no longer
    // counts towards any balance, so it is only loaded on request.
    if (settledAt != null) {
      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, size: 18, color: scheme.outline),
            const SizedBox(width: 8),
            Text(
              l10n.moneyAllSettledOn(moneyDateLabel(settledAt.toDate())),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.outline),
            ),
          ],
        ),
      ));
      if (_settledEntries == null) {
        widgets.add(Center(
          child: TextButton(
            onPressed: _loadingSettled ? null : _showSettledEntries,
            child: Text(_loadingSettled ? l10n.commonLoading : l10n.moneyShowEarlier),
          ),
        ));
      } else {
        addDays(_settledEntries!);
      }
    }
    return widgets;
  }

  Widget _entryTile(MoneyContext ctx, MoneyEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final settlement = entry.type == MoneyEntryType.settlement;
    final mine = ctx.myShareOf(entry);
    final involved = ctx.involvesMe(entry);

    String title;
    if (settlement) {
      final from = ctx.directory.properNameFor(ctx.resolve(entry.settlementFrom ?? ''));
      final to = ctx.directory.properNameFor(ctx.resolve(entry.settlementTo ?? ''));
      title = l10n.moneyPaymentTitle(from, to);
    } else {
      title = entry.description.isEmpty ? l10n.moneyExpense : entry.description;
    }

    // Below the title: the total and who put it in. On the right: what the
    // entry did to your balance, green when it went up and red when down. A
    // payment you sent or received only evens things out, so it is blue.
    final payers = entry.paidBy.keys.map(ctx.resolve).toSet();
    final String subtitle = settlement
        ? ctx.format.format(entry.amount)
        : payers.length != 1
            ? l10n.moneyPeoplePaid(payers.length, ctx.format.format(entry.amount))
            : payers.first == ctx.myUid
                ? l10n.moneyYouPaidAmount(ctx.format.format(entry.amount))
                : l10n.moneyPersonPaidAmount(
                    ctx.nameFor(payers.first), ctx.format.format(entry.amount));

    final String myLabel;
    if (!involved) {
      myLabel = l10n.moneyNotInvolved;
    } else if (settlement) {
      myLabel = mine > 0 ? l10n.moneyLabelYouPaid : l10n.moneyLabelYouReceived;
    } else if (mine > 0) {
      myLabel = l10n.moneyLabelYouLent;
    } else if (mine < 0) {
      // Not "your share": this is what the entry did to your balance, which is
      // your share minus whatever you put in. Someone who paid half of a bill
      // they are splitting has a share, but owes nothing for it.
      myLabel = l10n.moneyLabelYouOwe;
    } else {
      myLabel = l10n.moneyLabelYourShare;
    }
    final Color myColor;
    if (!involved || mine == 0) {
      myColor = scheme.outline;
    } else if (settlement) {
      myColor = Colors.blue.shade700;
    } else {
      myColor = mine > 0 ? Colors.green.shade700 : scheme.error;
    }

    // Somebody else's expense still belongs in the group's history, and is
    // still worth opening, but it should not read as something that concerns
    // you. Dimming the whole row says that without hiding anything.
    return Opacity(
      opacity: involved ? 1 : 0.45,
      child: ListTile(
      leading: CircleAvatar(
        backgroundColor: settlement ? scheme.tertiaryContainer : scheme.secondaryContainer,
        foregroundColor: settlement ? scheme.onTertiaryContainer : scheme.onSecondaryContainer,
        child: Icon(
          settlement ? Icons.handshake_outlined : moneyCategoryIcon(entry.category),
          size: 20,
        ),
      ),
      title: Row(
        children: [
          Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
          if (entry.imagePath != null)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.image_outlined, size: 16),
            ),
        ],
      ),
      subtitle: Text(subtitle),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(myLabel, style: TextStyle(fontSize: 12, color: myColor)),
          if (involved && mine != 0)
            Text(
              ctx.format.formatAbs(mine),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600, color: myColor),
            ),
        ],
      ),
      onTap: () => _open(EntryDetailPage(ctx: ctx, entry: entry)),
      ),
    );
  }
}
