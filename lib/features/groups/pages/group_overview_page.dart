import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';


import 'package:couple_planner/core/widgets/load_builders.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/groups/pages/create_group_page.dart';
import 'package:couple_planner/features/groups/pages/group_settings_page.dart';
import 'package:couple_planner/features/ingredients/pages/ingredient_admin_page.dart';
import 'package:couple_planner/features/recipes/pages/public_recipes_admin_page.dart';
import 'package:couple_planner/features/recipes/pages/shared_recipes_page.dart';
import 'package:couple_planner/features/settings/pages/ai_usage_overview_page.dart';
import 'package:couple_planner/features/settings/pages/dietary_preferences_page.dart';
import 'package:couple_planner/features/settings/pages/profile_page.dart';
import 'package:couple_planner/features/settings/pages/settings_page.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// Lists the groups the user belongs to: tap to make one active, open its
/// settings, or create a new group.
class GroupOverviewPage extends StatefulWidget {
  const GroupOverviewPage({
    super.key,
    required this.groupIds,
    required this.selectedGroup,
    required this.onSelect,
    required this.aiAccess,
    this.canEditIngredients = false,
    this.canEditPublicRecipes = false,
    this.viewAIUsage = false,
  });

  final List<String> groupIds;
  final String? selectedGroup;
  final void Function(String groupId) onSelect;
  final AiAccess aiAccess;
  final bool canEditIngredients;
  final bool canEditPublicRecipes;
  final bool viewAIUsage;

  @override
  State<GroupOverviewPage> createState() => _GroupOverviewPageState();
}

class _GroupOverviewPageState extends State<GroupOverviewPage> {
  final _db = firestore;
  late List<String> _groupIds;
  StreamSubscription? _groupsSub;

  @override
  void initState() {
    super.initState();
    _groupIds = List<String>.from(widget.groupIds);
    final uid = auth.currentUser?.uid;
    if (uid != null) {
      _groupsSub = _db
          .collection('users')
          .doc(uid)
          .collection('groups')
          .snapshots()
          .listen((snap) {
        if (mounted) setState(() => _groupIds = snap.docs.map((d) => d.id).toList());
      }, onError: (Object e) => debugPrint('Groups listener error: $e'));
    }
  }

  @override
  void dispose() {
    _groupsSub?.cancel();
    super.dispose();
  }

  Future<void> _createGroup() async {
    final newId = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CreateGroupPage()),
    );
    if (newId != null && mounted) {
      widget.onSelect(newId);
      Navigator.of(context).pop(); // close the overview, landing on the new group
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groupsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGroup,
        icon: const Icon(Icons.add),
        label: Text(l10n.groupsNew),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        children: [
          if (_groupIds.isEmpty)
            Padding(
              padding: EdgeInsets.all(24),
              child: Text(l10n.groupsEmpty, textAlign: TextAlign.center),
            ),
          for (final id in _groupIds)
            Card(
              child: ListTile(
                contentPadding: EdgeInsetsDirectional.only(start: 16.0, end: 8.0),
                leading: Icon(
                  id == widget.selectedGroup ? Icons.check_circle : Icons.group,
                  color: id == widget.selectedGroup ? Theme.of(context).colorScheme.primary : null,
                ),
                title: LoadDocumentBuilder(
                  docRef: _db.collection('groups').doc(id),
                  builder: (data) => Text((data['name'] ?? l10n.groupFallbackName).toString()),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_groupIds.length > 1)
                      IconButton(
                        icon: Icon(Icons.copy_outlined),
                        tooltip: l10n.groupsCopyRecipes,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SharedRecipesPage(sourceGroupId: id, showLeaveButton: false),
                          ),
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.person_add_alt),
                      tooltip: l10n.groupsShareInvite,
                      constraints: const BoxConstraints(),
                      onPressed: () => showGroupInvitePicker(context, id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: l10n.groupSettings,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => GroupSettingsPage(groupId: id)),
                      ),
                    ),
                  ],
                ),
                onTap: () {
                  widget.onSelect(id);
                  Navigator.of(context).pop();
                },
              ),
            ),
          ..._buildRecipeViewerSection(),
          const Divider(),
          if (widget.canEditIngredients)
            ListTile(
              leading: const Icon(Icons.fact_check),
              title: Text(l10n.groupsIngredients),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const IngredientAdminPage()),
              ),
            ),
          if (widget.canEditPublicRecipes)
            ListTile(
              leading: const Icon(Icons.restaurant_menu),
              title: Text(l10n.groupsPublicRecipes),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PublicRecipesAdminPage(groupId: widget.selectedGroup ?? ''),
                ),
              ),
            ),
          if (widget.viewAIUsage)
            ListTile(
              leading: const Icon(Icons.query_stats),
              title: Text(l10n.aiUsageTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiUsageOverviewPage()),
              ),
            ),
          if (widget.canEditIngredients || widget.canEditPublicRecipes || widget.viewAIUsage) const Divider(),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(l10n.profileTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.restaurant_outlined),
            title: Text(l10n.dietTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DietaryPreferencesPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: Text(l10n.groupsAppSettings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SettingsPage(access: widget.aiAccess)),
            ),
          ),
        ],
      ),
    );
  }

  /// A section listing the groups whose recipes the user may view (shown only
  /// when non-empty). Tapping one opens its recipes to browse and add.
  List<Widget> _buildRecipeViewerSection() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return const [];
    return [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db.collection('users').doc(uid).collection('recipe_groups').snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? const [];
          if (docs.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(l10n.groupsViewerGroups),
              ),
              for (final d in docs)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: LoadDocumentBuilder(
                      docRef: _db.collection('groups').doc(d.id),
                      builder: (data) => Text((data['name'] ?? l10n.groupFallbackName).toString()),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => SharedRecipesPage(sourceGroupId: d.id)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }
}
