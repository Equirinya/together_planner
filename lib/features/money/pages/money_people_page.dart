import 'dart:async';

import 'package:flutter/material.dart';

import 'package:couple_planner/features/money/money_context.dart';
import 'package:couple_planner/features/money/models/money_person.dart';
import 'package:couple_planner/core/widgets/readable_width.dart';
import 'package:couple_planner/core/language.dart';

/// Who can appear on an expense: the group's members, plus placeholders for
/// people who have no account yet.
///
/// A placeholder is linked to a real account by [MoneyPerson.claimedBy]. The
/// newcomer normally does that themselves from the banner on the Money tab;
/// this screen is the manual override, and the only place a link can be undone.
class MoneyPeoplePage extends StatefulWidget {
  const MoneyPeoplePage({super.key, required this.ctx});

  final MoneyContext ctx;

  @override
  State<MoneyPeoplePage> createState() => _MoneyPeoplePageState();
}

class _MoneyPeoplePageState extends State<MoneyPeoplePage> {
  bool _busy = false;

  /// This page is the one place that edits people, so it watches them itself
  /// rather than rendering the snapshot it was pushed with — otherwise an add,
  /// rename or link would only appear after leaving and coming back.
  StreamSubscription<List<MoneyPerson>>? _peopleSub;
  StreamSubscription<Set<String>>? _hiddenSub;
  List<MoneyPerson>? _people;
  Set<String>? _hidden;

  MoneyContext get ctx => widget.ctx;

  @override
  void initState() {
    super.initState();
    _peopleSub = ctx.repo.watchPeople().listen((people) {
      if (mounted) setState(() => _people = people);
    }, onError: (Object e) => debugPrint('money people: $e'));
    _hiddenSub = ctx.repo.watchHiddenMembers().listen((hidden) {
      if (mounted) setState(() => _hidden = hidden);
    }, onError: (Object e) => debugPrint('money hidden members: $e'));
  }

  @override
  void dispose() {
    _peopleSub?.cancel();
    _hiddenSub?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askName({String initial = ''}) {
    return showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(initial: initial),
    );
  }

  Future<void> _addPerson() async {
    final name = await _askName();
    if (name == null || name.isEmpty) return;
    await _run(() => ctx.repo.addPerson(name), l10n.moneyAddPersonFailed);
  }

  Future<void> _linkTo(MoneyPerson person) async {
    final uid = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.moneyLinkPersonTo(person.name)),
        children: [
          for (final memberUid in ctx.directory.memberUids)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(memberUid),
              child: Text(ctx.directory.properNameFor(memberUid)),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(l10n.moneyLinkNobody),
          ),
        ],
      ),
    );
    if (uid == null) return;
    await _run(
      () => ctx.repo.setPersonClaim(person.id, uid.isEmpty ? null : uid),
      l10n.moneyLinkFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = List<MoneyPerson>.of(_people ?? ctx.directory.people)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // Once a placeholder is linked, it stops being a person in its own right:
    // resolve() folds it onto the member, so every balance, expense and
    // settle-up line already says the member's name. Listing it separately
    // just shows the same human twice.
    //
    // It cannot simply disappear, though, or a wrong link could never be
    // undone. So it moves onto the member it points at, and keeps its own row
    // only when its claimer is no longer in the group, which would otherwise
    // strand it with no way back.
    final linkedTo = <String, List<MoneyPerson>>{};
    for (final person in all) {
      final claimer = person.claimedBy;
      if (claimer != null && ctx.directory.memberUids.contains(claimer)) {
        (linkedTo[claimer] ??= <MoneyPerson>[]).add(person);
      }
    }
    final ghosts = all
        .where((p) => !linkedTo.values.any((list) => list.contains(p)))
        .toList();

    // Your alias is your business. It shows on your own row so you can undo a
    // wrong pick, and nobody else has to see that Ben is also "Ben's flatmate".
    // Admins still see everyone's, because they are the ones who repair a
    // claim somebody else made by mistake.
    List<MoneyPerson> visibleLinks(String uid) =>
        (uid == ctx.myUid || ctx.isAdmin)
            ? (linkedTo[uid] ?? const <MoneyPerson>[])
            : const <MoneyPerson>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moneyPeople)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addPerson,
        icon: const Icon(Icons.person_add_alt),
        label: Text(l10n.moneyAddPerson),
      ),
      body: ReadableWidth(child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _Header(l10n.moneyMembers),
          for (final uid in ctx.directory.memberUids)
            _memberTile(uid, visibleLinks(uid)),
          _Header(l10n.moneyNotInGroupYet),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              l10n.moneyNotInGroupYetHint,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (ghosts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(l10n.moneyNobodyYet, style: const TextStyle(fontSize: 13)),
            ),
          for (final person in ghosts) _personTile(person),
        ],
      )),
    );
  }

  Widget _memberTile(String uid, List<MoneyPerson> linked) {
    final hidden = (_hidden ?? ctx.directory.hiddenMembers).contains(uid);
    final notes = <String>[
      if (uid == ctx.myUid) l10n.moneyNoteYou,
      if (hidden) l10n.moneyNoteHidden,
      if (linked.isNotEmpty) l10n.moneyNoteAlsoAddedAs(linked.map((p) => p.name).join(', ')),
    ];

    return ListTile(
      leading: CircleAvatar(
        child: Icon(hidden ? Icons.visibility_off_outlined : Icons.person_outline),
      ),
      title: Text(
        ctx.directory.properNameFor(uid),
        style: TextStyle(
          decoration: hidden ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: notes.isEmpty
          ? null
          : Text(notes.join(' · '), style: const TextStyle(fontSize: 12)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(ctx.format.format(ctx.netFor(uid))),
          PopupMenuButton<String>(
            enabled: !_busy,
            onSelected: (action) {
              if (action == 'hide') {
                _run(() => ctx.repo.setMemberHidden(uid, !hidden),
                    l10n.moneyChangeFailed);
              } else {
                _run(() => ctx.repo.setPersonClaim(action, null),
                    l10n.moneyUnlinkFailed);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'hide',
                child: Text(hidden ? l10n.moneyShowInSplitting : l10n.moneyHideFromSplitting),
              ),
              // Placeholder ids are Firestore auto-ids, so they never collide
              // with 'hide'.
              for (final person in linked)
                PopupMenuItem(
                  value: person.id,
                  child: Text(l10n.moneyUnlinkName(person.name)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _personTile(MoneyPerson person) {
    // Anything reaching here is unlinked, or linked to somebody who has since
    // left the group.
    final stranded = person.isClaimed;

    return ListTile(
      leading: CircleAvatar(
        child: Icon(stranded ? Icons.link_off : Icons.person_outline),
      ),
      title: Text(
        person.name,
        style: TextStyle(
          decoration: person.archived ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        stranded
            ? l10n.moneyLinkedToFormer
            : (person.archived ? l10n.moneyArchived : l10n.moneyNotLinked),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: PopupMenuButton<String>(
        enabled: !_busy,
        onSelected: (action) async {
          switch (action) {
            case 'rename':
              final name = await _askName(initial: person.name);
              if (name == null || name.isEmpty) return;
              await _run(() => ctx.repo.renamePerson(person.id, name),
                  l10n.moneyRenameFailed);
            case 'archive':
              await _run(
                  () => ctx.repo.setPersonArchived(person.id, !person.archived),
                  l10n.moneyArchiveFailed);
            case 'claim':
              await _run(() => ctx.repo.setPersonClaim(person.id, ctx.myUid),
                  l10n.moneyClaimFailed);
            case 'link':
              await _linkTo(person);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: 'rename', child: Text(l10n.moneyRename)),
          PopupMenuItem(
            value: 'archive',
            child: Text(person.archived ? l10n.moneyUnarchive : l10n.moneyArchive),
          ),
          if (!stranded)
            PopupMenuItem(value: 'claim', child: Text(l10n.moneyThatsMe)),
          if (ctx.isAdmin)
            PopupMenuItem(value: 'link', child: Text(l10n.moneyLinkToMember)),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Asks for a name.
///
/// Owns its own controller on purpose. Creating one in the caller and
/// disposing it once `showDialog` completes tears it out from under a
/// TextField that is still mounted for the dialog's exit animation, which
/// crashes the element teardown.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial.isEmpty ? l10n.moneyAddAPerson : l10n.moneyRename),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(hintText: l10n.moneyName),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.commonSave)),
      ],
    );
  }
}
