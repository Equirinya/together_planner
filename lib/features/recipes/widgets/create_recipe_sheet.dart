import 'package:flutter/material.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/recipes/widgets/empty_recipes_state.dart' show ShareTip;
import 'package:couple_planner/features/recipes/widgets/recipe_suggestion.dart';
import 'package:couple_planner/features/settings/ai_feature_settings.dart';
import 'package:couple_planner/core/language.dart';

/// What the user chose in the create-recipe menu.
enum CreateRecipeType { blank, photo, text }

/// The result popped by [CreateRecipeSheet].
class CreateRecipeResult {
  const CreateRecipeResult(this.type, [this.text]);
  final CreateRecipeType type;
  final String? text;
}

/// Create-recipe menu: a blank recipe is the default action. AI-driven
/// creation (from a photo or from text/a link) is offered underneath as a
/// secondary option, only when the user's plan allows recipe generation.
class CreateRecipeSheet extends StatefulWidget {
  const CreateRecipeSheet({super.key, required this.access, this.initialText = ''});

  final AiAccess access;

  /// What was typed in the recipe search, so a search with no match can become
  /// the new recipe's name (or its AI prompt) without typing it again.
  final String initialText;

  @override
  State<CreateRecipeSheet> createState() => _CreateRecipeSheetState();
}

class _CreateRecipeSheetState extends State<CreateRecipeSheet> {
  late final _controller = TextEditingController(text: widget.initialText.trim());
  String? _textError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _createBlank() {
    final text = _controller.text.trim();
    Navigator.pop(
      context,
      CreateRecipeResult(CreateRecipeType.blank, text.isEmpty ? null : text),
    );
  }

  void _createWithAi(CreateRecipeType type) {
    final text = _controller.text.trim();
    if (type == CreateRecipeType.text && text.length < 3) {
      setState(() {
        _textError = text.isEmpty
            ? l10n.recipeCreateEnterText
            : l10n.recipeCreateTooShort;
      });
      return;
    }
    Navigator.pop(context, CreateRecipeResult(type, text.isEmpty ? null : text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final canUseAi = widget.access.canGenerateRecipes && AiFeatureSettings.generationEnabled.value;
    // A pasted link turns the sheet into a single "from website" button: a
    // blank recipe named after a URL is never what was meant.
    final hasLink = canUseAi && extractUrl(_controller.text) != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + insets),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.recipeNew, style: theme.textTheme.titleLarge),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            // Rebuilt on every change so the buttons follow a pasted link.
            onChanged: (_) => setState(() => _textError = null),
            onSubmitted: (_) =>
                hasLink ? _createWithAi(CreateRecipeType.text) : _createBlank(),
            decoration: InputDecoration(
              labelText: canUseAi ? l10n.recipeCreateFieldAi : l10n.moneyName,
              hintText: canUseAi ? l10n.recipeCreateHintAi : l10n.recipeCreateHint,
              errorText: _textError,
            ),
          ),
          const SizedBox(height: 20),
          if (canUseAi && !widget.access.hasGenerationQuota)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                l10n.aiLimitReachedShort,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          // A link: one button, the recipe comes from the page. Otherwise the
          // typed text either is what the AI writes a recipe from (or its
          // photos) on the left, or names an empty recipe on the right: taller
          // than one AI button, centred next to the two. Pasting or removing a
          // link cross-fades between the two while the height follows.
          if (canUseAi)
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.96, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, if (current != null) current],
                ),
                child: hasLink
                    ? SizedBox(
                        key: const ValueKey('link'),
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: widget.access.hasGenerationQuota
                              ? () => _createWithAi(CreateRecipeType.text)
                              : null,
                          icon: const Icon(Icons.public),
                          label: Text(l10n.recipeCreateFromWebsite),
                        ),
                      )
                    : Row(
                        key: const ValueKey('buttons'),
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: widget.access.hasGenerationQuota
                                      ? () => _createWithAi(CreateRecipeType.text)
                                      : null,
                                  icon: const Icon(Icons.auto_awesome_outlined),
                                  label: Text(l10n.recipeCreateWithAi, textAlign: TextAlign.center),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: widget.access.hasGenerationQuota
                                      ? () => _createWithAi(CreateRecipeType.photo)
                                      : null,
                                  icon: const Icon(Icons.photo_camera_outlined),
                                  label: Text(l10n.recipeCreateFromPhotos, textAlign: TextAlign.center),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 72,
                              child: FilledButton(
                                onPressed: _createBlank,
                                // Less side padding than usual, so the label fits
                                // on two lines at most under the icon.
                                style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 12)),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.note_add_outlined, size: 20),
                                    const SizedBox(height: 4),
                                    Text(l10n.recipeCreateEmpty, textAlign: TextAlign.center),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            )
          else
            FilledButton(
              onPressed: _createBlank,
              child: Text(l10n.recipeCreateEmpty),
            ),
          // The same tip as under the recipe grid: recipes can also be shared
          // straight into the app.
          if (canUseAi) const ShareTip(padding: EdgeInsets.fromLTRB(8, 16, 8, 0)),
        ],
      ),
    );
  }
}
