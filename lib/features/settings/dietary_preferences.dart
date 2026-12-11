import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:couple_planner/core/language.dart';

/// Preset dietary preference labels. Stored as-is in users/{uid}.dietaryPreferences
/// alongside any free-text entries the user adds.
const List<String> kDietaryOptions = [
  'Vegetarian',
  'Vegan',
  'Pescatarian',
  'Gluten-free',
  'Lactose-free',
  'Nut-free',
  'Halal',
  'Kosher',
  'Jain',
  'Low-carb',
];

class _DietaryOption {
  const _DietaryOption(this.label, this.icon);
  final String label;
  final IconData icon;
}

// Row 1: main diets
final List<_DietaryOption> _kMainDietOptions = [
  _DietaryOption('Vegan', Icons.spa),
  _DietaryOption('Vegetarian', Icons.eco),
  _DietaryOption('Pescatarian', MdiIcons.fish),
];

// Row 2: religion-related diets
final List<_DietaryOption> _kReligionOptions = [
  _DietaryOption('Halal', MdiIcons.foodHalal),
  _DietaryOption('Kosher', MdiIcons.foodKosher),
  _DietaryOption('Jain', MdiIcons.om),
];

// Row 3: dietary restrictions (smaller buttons, 4 per row)
final List<_DietaryOption> _kRestrictionOptions = [
  _DietaryOption('Gluten-free', MdiIcons.barleyOff),
  _DietaryOption('Lactose-free', MdiIcons.cowOff),
  _DietaryOption('Nut-free', MdiIcons.peanutOff),
  _DietaryOption('Low-carb', Icons.fitness_center),
];

/// Returns the icon for a dietary tag, or null if not a known dietary option.
/// Matching is case-insensitive and ignores hyphens and spaces,
/// so "Nut-free", "nut free", and "nutfree" all match.
// Maps normalized tag labels (lowercase, no spaces/hyphens) to icons.
// Keys must be pre-normalized. To add a language, append its terms here.
// Normalization strips spaces and hyphens, so "nut-free", "nut free" and
// "nutfree" all resolve to the same key "nutfree".
final Map<String, IconData> _kDietaryTagIcons = {
  // — English —
  'vegan':        Icons.spa,
  'vegetarian':   Icons.eco,
  'pescatarian':  MdiIcons.fish,
  'glutenfree':   MdiIcons.barleyOff,
  'lactosefree':  MdiIcons.cowOff,
  'nutfree':      MdiIcons.peanutOff,
  'halal':        MdiIcons.foodHalal,
  'kosher':       MdiIcons.foodKosher,
  'jain':         MdiIcons.om,
  'lowcarb':      Icons.fitness_center,
  // — German —
  'vegetarisch':      Icons.eco,
  'pescetarisch':     MdiIcons.fish,
  'glutenfrei':       MdiIcons.barleyOff,
  'laktosefrei':      MdiIcons.cowOff,
  'nussfrei':         MdiIcons.peanutOff,
  'koscher':          MdiIcons.foodKosher,
  'kohlenhydratarm':  Icons.fitness_center,
};

String _normalizeDietaryTag(String tag) =>
    tag.toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '');

/// Returns the icon for a dietary tag, or null if not recognised.
/// Matching is case-insensitive and ignores spaces and hyphens.
IconData? dietaryTagIcon(String tag) =>
    _kDietaryTagIcons[_normalizeDietaryTag(tag)];

/// Maps each canonical (English, as in [kDietaryOptions]) standard diet label
/// to every recognized synonym across supported content languages, normalized
/// via [_normalizeDietaryTag]. Used to match a `#tag` search term against a
/// recipe's `dietary` field (always stored as canonical English labels)
/// regardless of which language the search term or the recipe happen to be in.
/// To add a language, append its normalized terms to the relevant entry.
final Map<String, Set<String>> _kDietarySynonyms = {
  'Vegan': {'vegan'},
  'Vegetarian': {'vegetarian', 'vegetarisch'},
  'Pescatarian': {'pescatarian', 'pescetarisch'},
  'Gluten-free': {'glutenfree', 'glutenfrei'},
  'Lactose-free': {'lactosefree', 'laktosefrei'},
  'Nut-free': {'nutfree', 'nussfrei'},
  'Halal': {'halal'},
  'Kosher': {'kosher', 'koscher'},
  'Jain': {'jain'},
  'Low-carb': {'lowcarb', 'kohlenhydratarm'},
};

/// Returns the canonical (English) dietary label that [tag] refers to (e.g.
/// "glutenfrei" or "gluten-free" -> "Gluten-free"), or null if [tag] isn't a
/// recognized dietary synonym in any supported language.
String? canonicalDietaryLabel(String tag) {
  final normalized = _normalizeDietaryTag(tag);
  for (final entry in _kDietarySynonyms.entries) {
    if (entry.value.contains(normalized)) return entry.key;
  }
  return null;
}

/// All recognized synonyms (across every supported content language) for a
/// canonical dietary label such as "Gluten-free" (matched case-insensitively),
/// e.g. "gluten-free" -> {"glutenfree", "glutenfrei"}; empty if [label] isn't
/// a recognized standard diet. Used to make free-text recipe search find a
/// recipe's `dietary` labels regardless of which language the query is in.
Set<String> dietarySynonyms(String label) {
  final lower = label.toLowerCase();
  for (final entry in _kDietarySynonyms.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return const {};
}

/// The mutually-implying diets, strictest first: vegan implies vegetarian
/// implies pescatarian, so a recipe usually carries all three and only the
/// tightest one that applies is worth showing.
const List<String> kPrimaryDietOrder = ['Vegan', 'Vegetarian', 'Pescatarian'];

/// How a dietary label is shown: a standard diet in the app language (the
/// stored value stays the canonical English label), anything else as typed.
String dietaryDisplayLabel(String label) => switch (canonicalDietaryLabel(label)) {
      'Vegetarian' => l10n.dietVegetarian,
      'Vegan' => l10n.dietVegan,
      'Pescatarian' => l10n.dietPescatarian,
      'Gluten-free' => l10n.dietGlutenFree,
      'Lactose-free' => l10n.dietLactoseFree,
      'Nut-free' => l10n.dietNutFree,
      'Halal' => l10n.dietHalal,
      'Kosher' => l10n.dietKosher,
      'Jain' => l10n.dietJain,
      'Low-carb' => l10n.dietLowCarb,
      _ => label,
    };

/// Drops the implied members of [kPrimaryDietOrder] from a recipe's `dietary`
/// list, keeping only the strictest one it satisfies. Everything else (
/// gluten-free, halal, custom entries…) is passed through untouched, in the
/// original order and with the original casing.
///
/// Matching goes through [canonicalDietaryLabel], so a German "Vegetarisch"
/// collapses against an English "Vegan" just as well.
List<String> collapseDietaryLabels(Iterable<String> dietary) {
  final labels = dietary.toList();
  String? strictest;
  for (final primary in kPrimaryDietOrder) {
    if (labels.any((d) => canonicalDietaryLabel(d) == primary)) {
      strictest = primary;
      break;
    }
  }

  final result = <String>[];
  var primaryShown = false;
  for (final label in labels) {
    final canonical = canonicalDietaryLabel(label);
    if (canonical != null && kPrimaryDietOrder.contains(canonical)) {
      // Keep the first mention of the strictest diet, drop the rest.
      if (canonical != strictest || primaryShown) continue;
      primaryShown = true;
    }
    result.add(label);
  }
  return result;
}

/// Lets the user pick preset dietary preferences and add their own. Controlled:
/// reports the full list (presets + custom) via [onChanged].
class DietaryPreferencesSelector extends StatefulWidget {
  const DietaryPreferencesSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.showCustomEntriesInfo = true,
    this.allowCustomEntries = true,
  });

  final List<String> value;
  final ValueChanged<List<String>> onChanged;

  /// Whether to show the "Custom entries aren't considered for suggestions…"
  /// note below the custom-entry chips. Only true for suggestions-driven
  /// contexts (the normal dietary settings page) — not relevant where custom
  /// entries ARE fully considered, e.g. the meal-plan flow.
  final bool showCustomEntriesInfo;

  /// Whether free-text entries are offered at all.
  ///
  /// False where they genuinely cannot be honoured: Swipe to Plan filters an
  /// existing recipe corpus by the canonical `dietary` tags in
  /// [kDietaryOptions], and there is nothing to match "no shellfish" against.
  /// Rather than accept an entry and quietly ignore it, the chips, the note and
  /// the input are all hidden — the user's stored custom entries are untouched,
  /// they just aren't part of this decision.
  final bool allowCustomEntries;

  @override
  State<DietaryPreferencesSelector> createState() => _DietaryPreferencesSelectorState();
}

class _DietaryPreferencesSelectorState extends State<DietaryPreferencesSelector> {
  late List<String> _selected = List.of(widget.value);
  final TextEditingController _customCtrl = TextEditingController();

  @override
  void didUpdateWidget(covariant DietaryPreferencesSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _selected = List.of(widget.value);
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged(List.of(_selected));

  void _toggle(String option) {
    setState(() {
      if (!_selected.remove(option)) _selected.add(option);
    });
    _emit();
  }

  void _addCustom() {
    final text = _customCtrl.text.trim();
    if (text.isEmpty) return;
    if (!_selected.any((e) => e.toLowerCase() == text.toLowerCase())) {
      setState(() => _selected.add(text));
      _emit();
    }
    _customCtrl.clear();
  }

  void _remove(String entry) {
    setState(() => _selected.remove(entry));
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final custom = _selected.where((e) => !kDietaryOptions.contains(e)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in [_kMainDietOptions, _kReligionOptions]) ...[
          _OptionRow(options: row, selected: _selected, onTap: _toggle),
          const SizedBox(height: 12),
        ],
        _OptionRow(options: _kRestrictionOptions, selected: _selected, onTap: _toggle, small: true),
        if (widget.allowCustomEntries) ...[
          const SizedBox(height: 24),
          // Custom entries
          if (custom.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final entry in custom)
                  InputChip(
                    avatar: Icon(Icons.restaurant_outlined,
                        size: 16, color: Theme.of(context).colorScheme.onPrimary),
                    label: Text(entry),
                    showCheckmark: false,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary),
                    deleteIconColor: Theme.of(context).colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    onDeleted: () => _remove(entry),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          // Info text
          if (widget.showCustomEntriesInfo) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.dietCustomInfo,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          // Custom entry input
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customCtrl,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: l10n.dietCustomHint,
                  ),
                  onSubmitted: (_) => _addCustom(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                icon: const Icon(Icons.add),
                tooltip: l10n.commonAdd,
                onPressed: _addCustom,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Row widgets
// ---------------------------------------------------------------------------

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.options,
    required this.selected,
    required this.onTap,
    this.small = false,
  });

  final List<_DietaryOption> options;
  final List<String> selected;
  final void Function(String) onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          Expanded(
            child: DietaryOptionButton(
              label: dietaryDisplayLabel(options[i].label),
              icon: options[i].icon,
              checked: selected.contains(options[i].label),
              disabled: false,
              onTap: () => onTap(options[i].label),
              small: small,
            ),
          ),
          if (i < options.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Button widgets
// ---------------------------------------------------------------------------

/// A rounded, icon-led selectable card button. Used for the dietary
/// restriction row below and reused as-is by the meal-plan style selector
/// (lib/features/recipes/pages/meal_plan_flow.dart) so both pickers share the
/// same playful visual language.
class DietaryOptionButton extends StatelessWidget {
  const DietaryOptionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.checked,
    required this.disabled,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final IconData icon;
  final bool checked;
  final bool disabled;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Color cardColor = disabled
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
        : checked
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest;

    final Color contentColor = disabled
        ? colorScheme.onSurface.withValues(alpha: 0.38)
        : checked
            ? colorScheme.onPrimary
            : colorScheme.onSurfaceVariant;

    return Card(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: disabled ? null : onTap,
        child: Padding(
          padding: small
              ? const EdgeInsets.symmetric(vertical: 10, horizontal: 4)
              : const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: small ? 22 : 32, color: contentColor),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(color: contentColor, fontSize: small ? 11 : 13),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
