import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:couple_planner/features/settings/dietary_preferences.dart';
import 'package:couple_planner/features/settings/recipe_suggestion_notifier.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// Settings screen to view and edit the user's dietary preferences, stored in
/// their private profile (users/{uid}.dietaryPreferences).
class DietaryPreferencesPage extends StatefulWidget {
  const DietaryPreferencesPage({super.key});

  @override
  State<DietaryPreferencesPage> createState() => _DietaryPreferencesPageState();
}

class _DietaryPreferencesPageState extends State<DietaryPreferencesPage> {
  final String _uid = auth.currentUser!.uid;
  List<String> _prefs = [];
  bool _loading = true;

  DocumentReference<Map<String, dynamic>> get _userRef =>
      firestore.collection('users').doc(_uid);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await _userRef.get();
      final raw = snap.data()?['dietaryPreferences'];
      if (mounted) {
        setState(() {
          _prefs = raw is List ? raw.map((e) => e.toString()).toList() : [];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _save(List<String> value) {
    setState(() => _prefs = value);
    _userRef
        .set({'dietaryPreferences': value}, SetOptions(merge: true))
        .then((_) => RecipeSuggestionNotifier.notify())
        .catchError((e) {
          if (kDebugMode) debugPrint('Failed to save dietary preferences: $e');
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dietTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                DietaryPreferencesSelector(value: _prefs, onChanged: _save),
              ],
            ),
    );
  }
}
