import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:couple_planner/features/groups/invite_links.dart' as invites;
import 'package:couple_planner/core/widgets/load_builders.dart';
import 'package:couple_planner/features/auth/pages/onboarding_page.dart' show kOnboardingFeatures, FeatureSpec;
import 'package:couple_planner/features/money/services/money_format.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// Shows the invite-type picker and, if confirmed, creates and shares the link.
/// Can be called from any page that knows the [groupId].
Future<void> showGroupInvitePicker(BuildContext context, String groupId) async {
  final recipeViewer = await showDialog<bool>(
    context: context,
    builder: (context) => const _InviteTypeDialog(),
  );
  if (recipeViewer == null || !context.mounted) return;
  final uid = auth.currentUser?.uid;
  if (uid == null) return;
  try {
    final db = firestore;
    final ref = db.collection('groups').doc(groupId).collection('invites').doc();
    await ref.set({
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
      'createdBy': uid,
      if (recipeViewer) 'type': 'recipe_viewer',
    });
    final link = invites.buildInviteLink(groupId, ref.id);
    if (!context.mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: recipeViewer
          ? l10n.inviteShareRecipes(link)
          : l10n.inviteShareGroup(link),
      subject: l10n.inviteShareSubject,
      sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
    ));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.inviteCreateFailed)),
      );
    }
  }
}

/// Creates and shares a recipe-viewer invite link directly, skipping the
/// invite-type picker. Used by the recipe-viewer education hint so the user can
/// invite a viewer in one tap instead of sharing single recipes repeatedly.
Future<void> shareRecipeViewerInvite(BuildContext context, String groupId) async {
  final uid = auth.currentUser?.uid;
  if (uid == null) return;
  try {
    final db = firestore;
    final ref = db.collection('groups').doc(groupId).collection('invites').doc();
    await ref.set({
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
      'createdBy': uid,
      'type': 'recipe_viewer',
    });
    final link = invites.buildInviteLink(groupId, ref.id);
    if (!context.mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: l10n.inviteShareRecipes(link),
      subject: l10n.inviteShareSubject,
      sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
    ));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.inviteCreateFailed)),
      );
    }
  }
}

class _InviteTypeDialog extends StatelessWidget {
  const _InviteTypeDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(l10n.inviteAs),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _InviteTypeOption(
            icon: Icons.group,
            label: l10n.groupMembers,
            description: l10n.inviteMembersHint,
            onTap: () => Navigator.of(context).pop(false),
          ),
          const SizedBox(height: 8),
          _InviteTypeOption(
            icon: Icons.menu_book_outlined,
            label: l10n.groupRecipeViewers,
            description: l10n.inviteRecipeViewersHint,
            onTap: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}

class _InviteTypeOption extends StatelessWidget {
  const _InviteTypeOption({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(description, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class GroupSettingsPage extends StatefulWidget {
  const GroupSettingsPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends State<GroupSettingsPage> {
  final _db = firestore;
  final String _uid = auth.currentUser!.uid;

  StreamSubscription? _groupSub;
  StreamSubscription? _membersSub;
  StreamSubscription? _invitesSub;

  Map<String, dynamic>? _group;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _members = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _invites = [];
  bool _busy = false;

  DocumentReference<Map<String, dynamic>> get _groupRef => _db.collection('groups').doc(widget.groupId);

  @override
  void initState() {
    super.initState();
    _groupSub = _groupRef.snapshots().listen((s) {
      if (mounted) setState(() => _group = s.data());
    }, onError: (Object e) => debugPrint('Group listener error: $e'));
    _membersSub = _groupRef.collection('members').snapshots().listen((s) {
      if (mounted) setState(() => _members = s.docs);
    }, onError: (Object e) => debugPrint('Members listener error: $e'));
    _invitesSub = _groupRef.collection('invites').snapshots().listen((s) {
      if (mounted) setState(() => _invites = s.docs);
    }, onError: (Object e) => debugPrint('Invites listener error: $e'));
  }

  @override
  void dispose() {
    _groupSub?.cancel();
    _membersSub?.cancel();
    _invitesSub?.cancel();
    super.dispose();
  }

  // ── derived state ────────────────────────────────────────────────────────--

  List<QueryDocumentSnapshot<Map<String, dynamic>>> get _activeMembers =>
      _members.where((m) => m.data()['status'] != 'left').toList();

  List<QueryDocumentSnapshot<Map<String, dynamic>>> get _fullMembers =>
      _activeMembers.where((m) => m.data()['role'] != 'recipe_viewer').toList();

  List<QueryDocumentSnapshot<Map<String, dynamic>>> get _recipeViewers =>
      _activeMembers.where((m) => m.data()['role'] == 'recipe_viewer').toList();

  bool get _isAdmin => _activeMembers.any((m) => m.id == _uid && m.data()['role'] == 'admin');

  bool get _membersCanEditFeatures => _group?['membersCanEditFeatures'] as bool? ?? true;
  bool get _membersCanInvite => _group?['membersCanInvite'] as bool? ?? true;
  bool get _membersCanDeleteRecipes => _group?['membersCanDeleteRecipes'] as bool? ?? true;
  bool get _membersCanEditExpenses => _group?['membersCanEditExpenses'] as bool? ?? true;

  bool get _canEditFeatures => _isAdmin || _membersCanEditFeatures;
  bool get _canInvite => _isAdmin || _membersCanInvite;

  List<String> get _enabledFeatures =>
      ((_group?['enabledFeatures'] as List?) ?? const []).map((e) => e.toString()).toList();

  /// Currency for the money feature. Absent on groups created before it
  /// existed, and on anybody who never picked one — MoneyFormat falls back to
  /// the same default.
  String get _currency => (_group?['currency'] as String?) ?? 'EUR';

  // ── actions ──────────────────────────────────────────────────────────────--

  Future<void> _setDefaultPage(String key) => _groupRef.update({'defaultPage': key});

  Future<void> _toggleFeature(String key) async {
    final enabled = List<String>.from(_enabledFeatures);
    if (enabled.contains(key)) {
      if (enabled.length <= 1) {
        _snack(l10n.groupKeepOneFeature);
        return;
      }
      enabled.remove(key);
    } else {
      enabled.add(key);
    }
    // Re-order by the canonical feature order.
    final ordered = kOnboardingFeatures.where((f) => enabled.contains(f.key)).map((f) => f.key).toList();
    final defaultPage = _group?['defaultPage'] as String?;
    final update = <String, dynamic>{'enabledFeatures': ordered};
    if (defaultPage == null || !ordered.contains(defaultPage)) {
      update['defaultPage'] = ordered.first;
    }
    await _groupRef.update(update);
  }

  Future<void> _setBoolSetting(String field, bool value) => _groupRef.update({field: value});

  /// Picks the group's money currency. Admin-only, and confirmed, because
  /// changing it re-labels every past amount without converting any of them.
  Future<void> _pickCurrency() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.groupCurrency,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            for (final code in MoneyFormat.common)
              ListTile(
                title: Text('$code  ${MoneyFormat(code).symbol}'),
                trailing: code == _currency ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(code),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == _currency) return;
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.groupChangeCurrencyQuestion),
        content: Text(l10n.groupChangeCurrencyBody(picked)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.groupChange),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _groupRef.update({'currency': picked});
    } catch (_) {
      _snack(l10n.groupCurrencyFailed);
    }
  }

  Future<void> _renameGroup() async {
    final controller = TextEditingController(text: (_group?['name'] ?? '').toString());
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.groupName),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await _groupRef.update({'name': name.trim()});
    }
  }

  Future<void> _pickAndShareInvite() async {
    final recipeViewer = await showDialog<bool>(
      context: context,
      builder: (context) => const _InviteTypeDialog(),
    );
    if (recipeViewer == null || !mounted) return;
    await _createAndShareInvite(recipeViewer: recipeViewer);
  }

  Future<void> _createAndShareInvite({bool recipeViewer = false}) async {
    setState(() => _busy = true);
    try {
      final ref = _groupRef.collection('invites').doc();
      await ref.set({
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
        'createdBy': _uid,
        if (recipeViewer) 'type': 'recipe_viewer',
      });
      final link = invites.buildInviteLink(widget.groupId, ref.id);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        text: recipeViewer
            ? l10n.inviteShareRecipes(link)
            : l10n.inviteShareGroup(link),
        subject: l10n.inviteShareSubject,
        sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
      ));
    } catch (_) {
      _snack(l10n.inviteCreateFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revokeInvite(String inviteId) async {
    await _groupRef.collection('invites').doc(inviteId).delete();
  }

  Future<void> _removeMember(String uid) async {
    await _groupRef.collection('members').doc(uid).delete();
  }

  Future<void> _removeAllJoinedVia(String inviteId) async {
    final batch = _db.batch();
    for (final m in _activeMembers) {
      if (m.id != _uid && m.data()['joinedVia'] == inviteId) {
        batch.delete(m.reference);
      }
    }
    await batch.commit();
  }

  Future<void> _promote(String uid) async {
    await _groupRef.collection('members').doc(uid).update({'role': 'admin'});
  }

  Future<void> _upgradeToMember(String uid) async {
    await _groupRef.collection('members').doc(uid).update({'role': 'member'});
  }

  Future<void> _leave() async {
    // Don't let the last admin abandon a group that still has other members —
    // it would leave everyone unable to manage it.
    final others = _activeMembers.where((m) => m.id != _uid).toList();
    final otherAdmins = others.where((m) => m.data()['role'] == 'admin');
    if (_isAdmin && others.isNotEmpty && otherAdmins.isEmpty) {
      _snack(l10n.groupOnlyAdmin);
      return;
    }

    final confirmed = await _confirm(l10n.groupLeaveQuestion, l10n.groupLeaveBody);
    if (!confirmed) return;
    await _db.collection('users').doc(_uid).collection('groups').doc(widget.groupId).delete();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteGroup() async {
    final confirmed = await _confirm(l10n.groupDeleteQuestion, l10n.groupDeleteBody);
    if (!confirmed) return;
    setState(() => _busy = true);
    try {
      await invites.deleteGroup(widget.groupId);
      if (mounted) Navigator.of(context).pop();
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? l10n.groupDeleteFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ── helpers ──────────────────────────────────────────────────────────────--

  void _snack(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _confirm(String title, String body) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonConfirm)),
        ],
      ),
    );
    return res ?? false;
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_group == null) {
      return Scaffold(appBar: AppBar(title: Text(l10n.groupSettings)), body: const Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text((_group?['name'] ?? l10n.groupSettings).toString()),
        actions: [
          if (_isAdmin) IconButton(icon: const Icon(Icons.edit_outlined), tooltip: l10n.moneyRename, onPressed: _renameGroup),
        ],
      ),
      body: ListView(
        children: [
          ..._buildFeatures(),
          ..._buildMoney(),
          ..._buildInvites(),
          if (_isAdmin) ..._buildPermissions(),
          ..._buildMembers(),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.groupLeave),
            onTap: _busy ? null : _leave,
          ),
          if (_isAdmin)
            ListTile(
              leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
              title: Text(l10n.groupDelete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: _busy ? null : _deleteGroup,
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _featureTile(FeatureSpec f) {
    final enabled = _enabledFeatures.contains(f.key);
    final isDefault = (_group?['defaultPage'] as String? ?? _enabledFeatures.firstOrNull) == f.key;
    return ListTile(
      leading: Icon(f.icon),
      title: Text(f.label),
      subtitle: f.implemented ? null : Text(l10n.groupComingSoon),
      onTap: (f.implemented && _canEditFeatures) ? () => _toggleFeature(f.key) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (enabled)
            IconButton(
              icon: Icon(isDefault ? Icons.home : Icons.home_outlined),
              tooltip: l10n.groupSetDefaultPage,
              onPressed: (_canEditFeatures && !isDefault) ? () => _setDefaultPage(f.key) : () {},
            ),
          Checkbox(
            value: enabled,
            onChanged: (f.implemented && _canEditFeatures) ? (_) => _toggleFeature(f.key) : null,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildFeatures() {
    return [
      _SectionHeader(l10n.groupFeatures),
      if (!_canEditFeatures)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(l10n.groupOnlyAdminsFeatures, style: const TextStyle(fontSize: 13)),
        ),
      for (final f in kOnboardingFeatures) _featureTile(f),
    ];
  }

  /// Only shown when the group actually has the money feature on — an unused
  /// currency setting is just noise for a group that only shares a to-do list.
  List<Widget> _buildMoney() {
    if (!_enabledFeatures.contains('money')) return const [];
    return [
      _SectionHeader(l10n.notifMoneyTitle),
      ListTile(
        leading: const Icon(Icons.payments_outlined),
        title: Text(l10n.groupCurrencyTitle),
        subtitle: Text('$_currency  ${MoneyFormat(_currency).symbol}'),
        enabled: _isAdmin && !_busy,
        onTap: _pickCurrency,
      ),
      if (!_isAdmin)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(l10n.groupOnlyAdminsCurrency,
              style: const TextStyle(fontSize: 13)),
        ),
    ];
  }

  List<Widget> _buildPermissions() {
    return [
      _SectionHeader(l10n.groupPermissions),
      SwitchListTile(
        title: Text(l10n.groupMembersCanEditFeatures),
        value: _membersCanEditFeatures,
        onChanged: (v) => _setBoolSetting('membersCanEditFeatures', v),
      ),
      SwitchListTile(
        title: Text(l10n.groupMembersCanInvite),
        value: _membersCanInvite,
        onChanged: (v) => _setBoolSetting('membersCanInvite', v),
      ),
      SwitchListTile(
        title: Text(l10n.groupMembersCanDeleteRecipes),
        value: _membersCanDeleteRecipes,
        onChanged: (v) => _setBoolSetting('membersCanDeleteRecipes', v),
      ),
      // Only meaningful while money splitting is on.
      if (_enabledFeatures.contains('money'))
        SwitchListTile(
          title: Text(l10n.groupMembersCanEditExpenses),
          value: _membersCanEditExpenses,
          onChanged: (v) => _setBoolSetting('membersCanEditExpenses', v),
        ),
    ];
  }

  List<Widget> _buildInvites() {
    final now = DateTime.now();
    final active = _invites.where((d) {
      final exp = (d.data()['expiresAt'] as Timestamp?)?.toDate();
      return exp != null && exp.isAfter(now);
    }).toList();

    return [
      _SectionHeader(l10n.groupInviteLinks),
      if (_canInvite)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FilledButton.icon(
            onPressed: _busy ? null : _pickAndShareInvite,
            icon: const Icon(Icons.add_link),
            label: Text(l10n.groupCreateInvite),
          ),
        ),
      if (active.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.groupNoInvites, style: const TextStyle(fontSize: 13)),
        ),
      for (final inv in active) _inviteCard(inv),
    ];
  }

  Widget _inviteCard(QueryDocumentSnapshot<Map<String, dynamic>> inv) {
    final data = inv.data();
    final isRecipeViewer = data['type'] == 'recipe_viewer';
    final exp = (data['expiresAt'] as Timestamp?)?.toDate();
    final daysLeft = exp == null ? 0 : exp.difference(DateTime.now()).inDays;
    final createdBy = data['createdBy'] as String?;
    final canRevoke = _isAdmin || createdBy == _uid;
    final joiners = _fullMembers.where((m) => m.data()['joinedVia'] == inv.id).toList();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isRecipeViewer ? Icons.menu_book_outlined : Icons.group_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRecipeViewer ? l10n.groupRecipeViewers : l10n.groupMembers,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(l10n.groupInviteExpires(daysLeft),
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                if (canRevoke)
                  TextButton(onPressed: () => _revokeInvite(inv.id), child: Text(l10n.groupRevoke)),
              ],
            ),
            if (_isAdmin && joiners.isNotEmpty) ...[
              const Divider(),
              Row(
                children: [
                  Expanded(child: Text(l10n.groupJoinedViaLink(joiners.length), style: const TextStyle(fontWeight: FontWeight.w600))),
                  TextButton(onPressed: () => _removeAllJoinedVia(inv.id), child: Text(l10n.groupRemoveAll)),
                ],
              ),
              for (final m in joiners)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.person_outline),
                  title: _Username(uid: m.id),
                  trailing: IconButton(
                    icon: const Icon(Icons.person_remove_outlined),
                    tooltip: l10n.commonRemove,
                    onPressed: () => _removeMember(m.id),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMembers() {
    return [
      _SectionHeader(l10n.groupMembers),
      for (final m in _fullMembers) _memberTile(m),
      if (_recipeViewers.isNotEmpty) ...[
        _SectionHeader(l10n.groupRecipeViewers),
        for (final m in _recipeViewers) _recipeViewerTile(m),
      ],
    ];
  }

  Widget _recipeViewerTile(QueryDocumentSnapshot<Map<String, dynamic>> m) {
    final isMe = m.id == _uid;
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
      title: _Username(uid: m.id),
      subtitle: Text(l10n.groupCanViewRecipes),
      trailing: (!isMe && _isAdmin)
          ? PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'upgrade') _upgradeToMember(m.id);
                if (v == 'remove') _removeMember(m.id);
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'upgrade', child: Text(l10n.groupMakeFullMember)),
                PopupMenuItem(value: 'remove', child: Text(l10n.commonRemove)),
              ],
            )
          : null,
    );
  }

  Widget _memberTile(QueryDocumentSnapshot<Map<String, dynamic>> m) {
    final isMe = m.id == _uid;
    final role = (m.data()['role'] ?? 'member').toString();
    final isMemberAdmin = role == 'admin';

    Widget? trailing;
    if (isMe) {
      trailing = SizedBox(
        width: 48,
        child: Center(child: Text(l10n.moneyYou)),
      );
    } else if (_isAdmin) {
      trailing = PopupMenuButton<String>(
        onSelected: (v) {
          if (v == 'promote') _promote(m.id);
          if (v == 'remove') _removeMember(m.id);
        },
        itemBuilder: (context) => [
          if (!isMemberAdmin) PopupMenuItem(value: 'promote', child: Text(l10n.groupMakeAdmin)),
          PopupMenuItem(value: 'remove', child: Text(l10n.groupRemoveFromGroup)),
        ],
      );
    }

    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person)),
      title: _Username(uid: m.id),
      subtitle: Text(isMemberAdmin ? l10n.groupRoleAdmin : l10n.groupRoleMember),
      trailing: trailing,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

/// Shows a user's public username (from users_public/{uid}).
class _Username extends StatelessWidget {
  const _Username({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return LoadDocumentBuilder(
      docRef: firestore.collection('users_public').doc(uid),
      builder: (data) => Text((data['username'] ?? l10n.groupRoleMember).toString()),
    );
  }
}
