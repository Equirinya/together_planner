import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img_lib;

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/models/categories.dart' show categoryRank;
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/ingredients/services/ingredient_index.dart';
import 'package:couple_planner/features/ingredients/widgets/avatar.dart';
import 'package:couple_planner/features/ingredients/widgets/ingredient_search_sheet.dart';
import 'package:couple_planner/features/ingredients/widgets/quantity_editor.dart' show QuantityEditor;
import 'package:couple_planner/core/widgets/storage_image.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/features/recipes/services/adopt_public_recipe.dart';
import 'package:couple_planner/features/recipes/services/copy_group_recipe.dart';
import 'package:couple_planner/features/recipes/services/delete_recipe.dart';
import 'package:couple_planner/features/recipes/services/recipe_localization.dart';
import 'package:couple_planner/features/recipes/servings.dart';
import 'package:couple_planner/features/recipes/services/recipe_photos.dart' show kRecipeGenerationTimeout;
import 'package:couple_planner/features/recipes/services/recipe_share_education.dart';
import 'package:couple_planner/features/groups/invite_links.dart';
import 'package:couple_planner/features/groups/pages/group_settings_page.dart' show shareRecipeViewerInvite;
import 'package:couple_planner/features/settings/dietary_preferences.dart'
    show dietaryDisplayLabel, dietaryTagIcon, kPrimaryDietOrder;
import 'package:couple_planner/features/settings/ai_feature_settings.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/ai/ai_errors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show compute, kDebugMode;
import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:couple_planner/core/firebase.dart';

// =============================================================================
// Image rotation (runs in a background isolate via compute)
// =============================================================================

class _RotateJob {
  final Uint8List bytes;
  final bool isPng;
  final int turns;
  _RotateJob(this.bytes, this.isPng, this.turns);
}

Uint8List _rotateImageBytes(_RotateJob job) {
  final decoded = img_lib.decodeImage(job.bytes);
  if (decoded == null) throw Exception('Could not decode image');
  final rotated = img_lib.copyRotate(decoded, angle: 90 * job.turns);
  return Uint8List.fromList(
      job.isPng ? img_lib.encodePng(rotated) : img_lib.encodeJpg(rotated, quality: 90));
}

// =============================================================================
// Page
// =============================================================================

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({
    super.key,
    required this.groupId,
    required this.recipeId,
    this.editMode = false,
    this.access = AiAccess.locked,
    this.generating = false,
    this.offerAiGeneration = true,
    this.initialData,
    this.publicRecipeId,
    this.sharedSourceGroupId,
    this.canEditPublicRecipes = false,
    this.onTagTap,
    this.planRef,
    this.planServings,
  });

  final String groupId;
  final String recipeId;
  final bool editMode;
  final AiAccess access;

  /// When set, the page was opened from a cooking-plan entry: the servings
  /// control and ingredient amounts reflect [planServings] rather than the
  /// recipe's own default, and changing the count writes back to this plan doc
  /// instead of the shared recipe (so it never changes the recipe's default).
  final DocumentReference<Map<String, dynamic>>? planRef;

  /// The plan's stored serving count. Null on older plans without one; the page
  /// then falls back to the recipe's default until the user picks a count.
  final num? planServings;

  /// Called instead of the default behaviour when a tag chip is tapped (view
  /// mode only). The caller is responsible for closing this page and acting on
  /// the tag (e.g. entering it into a search field).
  final void Function(String tag)? onTagTap;

  /// When set, the page opens as a read-only preview of the public recipe with
  /// this id (localized), showing a "Save in own recipes" button instead of the
  /// edit/delete actions. Saving adopts it into the group and switches the same
  /// page over to the freshly created local recipe in place. [recipeId] is empty
  /// until then.
  final String? publicRecipeId;

  /// When set, the page opens as a read-only preview of a recipe belonging to
  /// another group (the recipe-viewer flow): [recipeId] is the source recipe's
  /// id inside this group. Saving copies it into [groupId] and switches the same
  /// page over to the freshly created local recipe in place. Reuses the same
  /// preview/adopt mechanism as [publicRecipeId].
  final String? sharedSourceGroupId;

  /// When true, a delete action is shown while previewing a public recipe.
  final bool canEditPublicRecipes;

  /// When true the recipe is being generated in the background: the page
  /// streams the document and shows shimmering placeholders for each part
  /// (title, steps, ingredients, image) until it arrives.
  final bool generating;

  /// Whether an empty recipe shows the big "Create with AI" button. Off when
  /// it was just made with "Create empty recipe", where the AI was the other
  /// choice right next to it.
  final bool offerAiGeneration;

  /// Already-loaded recipe data, used to paint the page (image, title) right
  /// away during the open transition instead of flashing a loading spinner.
  final Map<String, dynamic>? initialData;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  bool edit = false;

  TextEditingController? nameController;
  TextEditingController? descriptionController;
  List<TextEditingController>? stepsControllers;
  TextEditingController? tagsController;

  // For each step field, which entry of the *stored* steps array it came from,
  // or null for a step the user just added. Reordering moves these along with
  // the controllers, which is what lets a save carry the new order over to the
  // English base of a translated recipe (whose fields the editor never shows).
  List<int?> _stepOrigins = const [];

  Map<String, dynamic>? recipeData;
  Map<String, dynamic>? _rawRecipeData;
  late DocumentReference<Map<String, dynamic>> docRef;
  late CollectionReference<Map<String, dynamic>> ingredientsRef;

  // ── public preview / adoption ─────────────────────────────────────────────
  // While previewing a public recipe [_publicId] is set and the page reads from
  // the public_recipes collection. After the user saves it, [_savedRecipeId]
  // holds the new group recipe id and [_publicId] is cleared, so the page acts
  // like any other local recipe. [recipeId] resolves to whichever is active.
  String? _publicId;
  String? _sharedGroupId;
  String? _savedRecipeId;
  String? _destGroupName;
  bool _saving = false;
  bool get _isPublicPreview => _publicId != null;
  bool get _isSharedPreview => _sharedGroupId != null;
  // Any read-only preview (public recipe or another group's recipe) that offers
  // a "Save in own recipes" button instead of edit/delete.
  bool get _isPreview => _isPublicPreview || _isSharedPreview;
  String get recipeId => _savedRecipeId ?? widget.recipeId;

  late String lang;

  late List<String> images;
  late List<String> steps;
  late List<String> tags;
  // Standard diet labels the recipe satisfies (public recipes only — not
  // shown/edited as a regular tag, see _dietaryChipsToShow).
  List<String> dietary = [];
  List<String> _userDietaryPrefs = [];
  String? attribution;
  late int totalHour;
  late int totalMinute;
  late int prepHour;
  late int prepMinute;

  // ── servings ──────────────────────────────────────────────────────────────
  // The recipe's own count as stored; null means none (shown as "–"). In edit
  // mode the stepper changes it directly.
  double? _recipeServings;
  // The count before the stepper last went down into "–", so plus resumes
  // there instead of starting at 1.
  double? _clearedServings;
  // The count the stored ingredient amounts are for. Follows the document
  // outside edit mode. While editing it stays at the count editing started
  // with, so a changed count offers "Scale amounts" (and, once scaled, every
  // further step rescales).
  double _amountsServings = kDefaultServings;
  bool _autoScale = false;
  // Opened from a cooking plan: the plan's count. Outside edit mode this is
  // the count shown, the amounts are shown scaled to it, and the stepper
  // writes it back to the plan.
  double? _planServings;

  // The count on screen: the plan's in a plan view (outside edit mode), else
  // the recipe's own.
  double? get _shownServings => widget.planRef != null && !edit
      ? _planServings ?? _recipeServings ?? kDefaultServings
      : _recipeServings;

  // ── ingredients (live stream) ─────────────────────────────────────────────
  List<Map<String, dynamic>> ingredients = [];
  StreamSubscription? _ingredientsSub;

  // ── staged generation ─────────────────────────────────────────────────────
  // The set of parts still being generated, mirrored from the doc's `pending`
  // field. While non-empty the page streams the doc and shimmers those parts.
  Set<String> _pending = {};
  StreamSubscription? _docSub;
  bool get _isGenerating => _pending.isNotEmpty;

  // ── image carousel ─────────────────────────────────────────────────────────
  final PageController _imageController =
      PageController(viewportFraction: 7 / 9);

  // ── image upload / generation placeholders ────────────────────────────────
  // Each in-flight upload gets a unique key so multiple concurrent uploads
  // each show their own shimmer tile.
  int _uploadingCount = 0;
  bool _generatingImage = false;

  // ── AI state ──────────────────────────────────────────────────────────────
  final Set<String> _enhancing = {};
  // Maps a source image path to its accumulated preview rotation (quarter
  // turns) while a rotation is in flight. Re-tapping bumps the turn count,
  // cancels the previous upload and restarts, so the user can rotate again
  // without waiting. [_rotateGen] tokens invalidate superseded async work and
  // [_rotateUpload] holds the running upload so it can be cancelled.
  final Map<String, int> _rotating = {};
  final Map<String, int> _rotateGen = {};
  final Map<String, UploadTask> _rotateUpload = {};
  bool _loadingIngredients = false;
  bool _loadingSteps = false;

  /// The first ingredients snapshot has arrived, so an empty list really means
  /// none (and the "Create with AI" button can't flash on a full recipe).
  bool _ingredientsLoaded = false;

  /// Set from tapping "Create with AI" until the server marks the recipe as
  /// generating. Until then the document's `pending` and `generationError`
  /// may still be left over from an earlier attempt and are ignored.
  bool _awaitingGenerationStart = false;

  final _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');

  // ── lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    edit = widget.editMode;
    lang = LanguageService.instance.code.value;
    UnitsCache.instance.ensureLoaded();

    _publicId = widget.publicRecipeId;
    _sharedGroupId = widget.sharedSourceGroupId;
    _planServings = widget.planServings?.toDouble();

    if (widget.initialData != null) _applyData(widget.initialData!);

    if (_isPublicPreview) {
      _loadPublicPreview();
      _loadUserDietaryPrefs();
      return;
    }
    if (_isSharedPreview) {
      _loadSharedPreview();
      _loadDestGroupName();
      return;
    }

    _bindLocalRefs(widget.recipeId);

    _startIngredientsSubscription();
    if (widget.generating) {
      // Show every part as pending up front so shimmers appear immediately,
      // then let the document stream clear them one by one.
      _pending = {'title', 'steps', 'ingredients', 'image'};
      _docSub = docRef.snapshots().listen(
            _onDocSnap,
            onError: (Object e) => debugPrint('Recipe doc listener error: $e'),
          );
    } else {
      _loadRecipeMaybeGenerating();
    }
  }

  /// Initial load for a recipe not explicitly opened in generating mode: if the
  /// document turns out to still be generating (a non-empty `pending` field —
  /// e.g. a just-adopted recipe opened before generation finished), stream it
  /// and shimmer the pending parts, otherwise load it once as normal.
  Future<void> _loadRecipeMaybeGenerating() async {
    final doc = await docRef.get();
    if (!doc.exists || !mounted) return;
    final data = doc.data()!;
    final pending = (data['pending'] as List?)?.map((e) => e.toString()).toSet();
    if (pending != null && pending.isNotEmpty) {
      setState(() {
        _applyStreamData(data);
        _pending = pending;
      });
      _docSub = docRef.snapshots().listen(
            _onDocSnap,
            onError: (Object e) => debugPrint('Recipe doc listener error: $e'),
          );
    } else {
      setState(() => _applyData(data));
    }
  }

  void _bindLocalRefs(String id) {
    docRef = firestore
        .collection('groups')
        .doc(widget.groupId)
        .collection('recipes')
        .doc(id);
    ingredientsRef = docRef.collection('ingredients');
  }

  @override
  void dispose() {
    _ingredientsSub?.cancel();
    _docSub?.cancel();
    _imageController.dispose();
    nameController?.dispose();
    descriptionController?.dispose();
    tagsController?.dispose();
    for (final c in stepsControllers ?? const <TextEditingController>[]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── data loading ──────────────────────────────────────────────────────────

  void _applyData(Map<String, dynamic> rawData) {
    final data = localizeRecipeData(rawData, lang);
    recipeData = data;
    // Kept unlocalized as well: saving needs to know whether what the editor
    // showed was the base or a translation, and needs the base `steps` to
    // reorder them alongside the translated ones.
    _rawRecipeData = rawData;

    images = List<String>.from(data['images'] ?? []);
    steps = List<String>.from(data['steps'] ?? []);
    if (steps.isEmpty) steps = [''];
    tags = List<String>.from(data['tags'] ?? []);
    dietary = List<String>.from(data['dietary'] ?? []);
    attribution = data['attribution']?.toString();
    totalHour = ((data['time'] ?? 0) / 60).floor();
    totalMinute = (data['time'] ?? 0) % 60;
    prepHour = ((data['preparationTime'] ?? 0) / 60).floor();
    prepMinute = (data['preparationTime'] ?? 0) % 60;
    _recipeServings = (data['servings'] as num?)?.toDouble();
    // The stored amounts are for the document's count, which can still change
    // during generation (a placeholder 2, then the real count). While editing,
    // the count editing started with is kept instead (see [_amountsServings]).
    if (!edit) _amountsServings = _recipeServings ?? kDefaultServings;

    nameController ??= TextEditingController(text: data['name']);
    descriptionController ??=
        TextEditingController(text: data['description']);
    if (stepsControllers == null) _setStepControllers(steps);
    tagsController ??=
        TextEditingController(text: tags.map((e) => '#$e ').join(''));
  }

  /// Rebuilds the step fields from [values] (in display language) and resets
  /// each field's origin to its position in the stored array — the two are
  /// parallel whenever steps come straight out of the document.
  void _setStepControllers(List<String> values) {
    for (final c in stepsControllers ?? const <TextEditingController>[]) {
      c.dispose();
    }
    stepsControllers =
        values.map((s) => TextEditingController(text: s)).toList();
    _stepOrigins = List<int?>.generate(values.length, (i) => i);
  }

  Future<void> _loadRecipe() async {
    final doc = await docRef.get();
    if (!doc.exists || !mounted) return;
    setState(() => _applyData(doc.data()!));
  }

  /// Loads a public recipe (localized to [lang], English base otherwise) into
  /// the page for a read-only preview. Mirrors the localization done when
  /// adopting so the previewed content matches what gets saved.
  Future<void> _loadPublicPreview() async {
    final publicRef = firestore.doc('public_recipes/$_publicId');
    final snap = await publicRef.get();
    if (!snap.exists || !mounted) return;
    final p = snap.data()!;
    final localized = lang == 'en'
        ? null
        : (p['translations'] as Map<String, dynamic>?)?[lang] as Map<String, dynamic>?;
    T field<T>(String key, T fallback) =>
        (localized?[key] ?? p[key] ?? fallback) as T;

    final imagePath = p['image'];
    final data = <String, dynamic>{
      'name': field<String>('name', ''),
      'description': field<String>('description', ''),
      'tags': field<List<dynamic>>('tags', const []),
      'dietary': List<dynamic>.from(p['dietary'] ?? const []),
      'steps': field<List<dynamic>>('steps', const []),
      'images': (imagePath is String && imagePath.isNotEmpty)
          ? <String>[imagePath]
          : <String>[],
      'servings': p['servings'],
      'time': p['time'] ?? 0,
      'preparationTime': p['preparationTime'] ?? 0,
      if (p['attribution'] != null) 'attribution': p['attribution'],
    };

    final ingSnap = await publicRef.collection('ingredients').get();
    final ings = <Map<String, dynamic>>[];
    for (final d in ingSnap.docs) {
      final dd = d.data();
      final il = lang == 'en'
          ? null
          : (dd['translations'] as Map<String, dynamic>?)?[lang]
              as Map<String, dynamic>?;
      ings.add({
        'id': d.id,
        'ingredientId': (dd['ingredientId'] as String?) ?? kUnknownIngredient,
        'displayName': il?['displayName'] ?? dd['displayName'] ?? '',
        'description': il?['description'] ?? dd['description'] ?? '',
        'quantity': Map<String, dynamic>.from(dd['quantity'] ?? const {}),
      });
    }

    if (!mounted) return;
    setState(() {
      _applyData(data);
      ingredients = ings;
    });
  }

  /// Loads the signed-in user's own dietary preferences, used to decide which
  /// of a public recipe's [dietary] labels are worth calling out as chips.
  Future<void> _loadUserDietaryPrefs() async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    final snap = await firestore.collection('users').doc(uid).get();
    final prefs = List<String>.from(snap.data()?['dietaryPreferences'] ?? []);
    if (mounted) setState(() => _userDietaryPrefs = prefs);
  }

  /// Loads another group's recipe (the recipe-viewer flow) into the page for a
  /// read-only preview. Mirrors what [copyGroupRecipe] writes, so the previewed
  /// content matches what gets saved.
  Future<void> _loadSharedPreview() async {
    final sourceRef = firestore
        .collection('groups')
        .doc(_sharedGroupId)
        .collection('recipes')
        .doc(widget.recipeId);
    final snap = await sourceRef.get();
    if (!snap.exists || !mounted) return;
    final s = snap.data()!;

    final data = <String, dynamic>{
      'name': s['name'] ?? '',
      'description': s['description'] ?? '',
      'tags': List<dynamic>.from(s['tags'] ?? const []),
      'dietary': List<dynamic>.from(s['dietary'] ?? const []),
      if (s['translations'] != null) 'translations': s['translations'],
      'steps': List<dynamic>.from(s['steps'] ?? const []),
      'images': List<String>.from(s['images'] ?? const []),
      'servings': s['servings'],
      'time': s['time'] ?? 0,
      'preparationTime': s['preparationTime'] ?? 0,
      if (s['attribution'] != null) 'attribution': s['attribution'],
    };

    final ingSnap = await sourceRef.collection('ingredients').get();
    final ings = <Map<String, dynamic>>[];
    for (final d in ingSnap.docs) {
      final dd = d.data();
      ings.add({
        'id': d.id,
        'ingredientId': (dd['ingredientId'] as String?) ?? kUnknownIngredient,
        'displayName': dd['displayName'] ?? '',
        'description': dd['description'] ?? '',
        'quantity': Map<String, dynamic>.from(dd['quantity'] ?? const {}),
      });
    }

    if (!mounted) return;
    setState(() {
      _applyData(data);
      ingredients = ings;
    });
  }

  Future<void> _loadDestGroupName() async {
    try {
      final snap = await firestore
          .collection('groups')
          .doc(widget.groupId)
          .get();
      final name = (snap.data()?['name'] ?? '').toString();
      if (mounted && name.isNotEmpty) setState(() => _destGroupName = name);
    } catch (_) {}
  }

  /// Adopts/copies the previewed recipe into the group, then switches this same
  /// page over to the new local recipe without a route change: the copied image
  /// is warmed into the cache first so the storage-path swap paints from cache
  /// with no reload, and the scroll offset is preserved.
  Future<void> _saveToOwnRecipes() async {
    if (!_isPreview) return;
    setState(() => _saving = true);
    try {
      final String newId;
      if (_isSharedPreview) {
        newId = await copyGroupRecipe(
          groupId: widget.groupId,
          sourceGroupId: _sharedGroupId!,
          sourceRecipeId: widget.recipeId,
          uid: auth.currentUser!.uid,
        );
      } else {
        final preload = await preloadPublicRecipe(_publicId!);
        final result = await adoptPublicRecipeFromPreload(
          groupId: widget.groupId,
          publicRecipeId: _publicId!,
          preload: preload,
          uid: auth.currentUser!.uid,
          lang: lang,
        );
        newId = result.recipeId;
        await result.imageUpload; // wait for image before switching the page
      }
      final newRef = firestore
          .collection('groups')
          .doc(widget.groupId)
          .collection('recipes')
          .doc(newId);
      final newSnap = await newRef.get();
      final newData = newSnap.data() ?? <String, dynamic>{};
      // Warm the cache for the copied image(s) so swapping to the local storage
      // path below finds them synchronously and does not flash a placeholder.
      for (final path in List<String>.from(newData['images'] ?? const [])) {
        try {
          await StorageImageCache.instance.getFile(path);
        } catch (_) {}
      }
      if (!mounted) return;
      _savedRecipeId = newId;
      _publicId = null;
      _sharedGroupId = null;
      _bindLocalRefs(newId);
      _startIngredientsSubscription();
      setState(() {
        _applyStreamData(newData);
        _saving = false;
      });
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _snack(l10n.recipeSaveFailed);
    }
  }

  /// Live document updates while the recipe is being generated. Each snapshot
  /// fills in whatever parts have arrived and clears the matching shimmer.
  void _onDocSnap(DocumentSnapshot<Map<String, dynamic>> snap) {
    if (!mounted) return;
    final data = snap.data();
    if (data == null) return;
    // Until the backend writes the `pending` field, keep the initial shimmers
    // (set in initState) — the client's own just-created doc has no `pending`
    // yet, and clearing it here would cancel the stream too early.
    var hasPending = data.containsKey('pending');
    if (_awaitingGenerationStart) {
      if (((data['pending'] as List?) ?? const []).isEmpty) {
        hasPending = false;
      } else {
        _awaitingGenerationStart = false;
      }
    }
    setState(() {
      _applyStreamData(data);
      if (hasPending) {
        _pending = (data['pending'] as List?)
                ?.map((e) => e.toString())
                .toSet() ??
            <String>{};
      }
    });
    if (!_awaitingGenerationStart && data['generationError'] == true) {
      _snack(switch (data['generationErrorCode']) {
        'inappropriate' => l10n.recipeRejectedInappropriate,
        'notRecipe' => l10n.recipeRejectedNotRecipe,
        _ => l10n.recipeGenerationUnfinished,
      });
    }
    if (hasPending && _pending.isEmpty) {
      _docSub?.cancel();
      _docSub = null;
    }
  }

  /// Like [_applyData] but always refreshes the editing controllers from the
  /// incoming data — used during generation, where fields stream in over time
  /// and the one-shot `??=` initialisation in [_applyData] would go stale.
  void _applyStreamData(Map<String, dynamic> data) {
    _applyData(data);
    // Read back through [recipeData] (set by [_applyData]) rather than the raw
    // [data] param, so these controllers pick up the localized name/tags/steps
    // too instead of the English base once translations land mid-generation.
    nameController?.text = recipeData?['name'] ?? '';
    descriptionController?.text = recipeData?['description'] ?? '';
    final newTags = List<String>.from(recipeData?['tags'] ?? []);
    tagsController?.text = newTags.map((e) => '#$e ').join('');
    final newSteps = List<String>.from(recipeData?['steps'] ?? []);
    if (newSteps.isNotEmpty) _setStepControllers(newSteps);
  }

  void _startIngredientsSubscription() {
    _ingredientsSub = ingredientsRef.snapshots().listen((snap) {
      if (!mounted) return;
      // Each ingredient shows the recipe's own name ("Dosentomaten"), in the
      // app language when the recipe has a translation for it. Never the
      // matched ingredient's base name ("Tomaten"): that one only picks the
      // icon and the category.
      final list = <Map<String, dynamic>>[
        for (final doc in snap.docs) {...localizeIngredientData(doc.data(), lang), 'id': doc.id},
      ];
      list.sort((a, b) => categoryRank((a['category'] as String?) ?? '')
          .compareTo(categoryRank((b['category'] as String?) ?? '')));
      setState(() {
        ingredients = list;
        _ingredientsLoaded = true;
      });
      for (final item in list) {
        if (item['ingredientId'] == kPendingIngredient) {
          resolvePendingItem(
            ingredientsRef.doc(item['id'] as String),
            (item['displayName'] ?? '').toString(),
            lang,
          );
        }
      }
    }, onError: (Object e) => debugPrint('Ingredients listener error: $e'));
  }

  Future<void> _reloadStepsOnly() async {
    final doc = await docRef.get();
    if (!mounted) return;
    steps = List<String>.from(doc.data()?['steps'] ?? []);
    if (steps.isEmpty) steps = [''];
    _setStepControllers(steps);
    setState(() {});
  }

  // ── servings ──────────────────────────────────────────────────────────────

  void _stepServings({required bool up}) {
    final shown = _shownServings;
    // Plan view: the count belongs to the plan, not the recipe. Only the plan
    // doc changes; the amounts are scaled on screen. A plan always cooks for
    // some number of people, so there is no "–" here.
    if (widget.planRef != null && !edit) {
      final v = up ? nextServings(shown!) : prevServings(shown!);
      if (v == null) return;
      setState(() => _planServings = v);
      widget.planRef!.update({'servings': servingsForStore(v)});
      return;
    }
    if (!up && shown == null) return;
    // Plus from "–" resumes the count it was cleared from (or 1); minus past
    // 0.25 clears the count to "–" (stored as null).
    final double? v = !up
        ? prevServings(shown!)
        : shown == null
            ? (_clearedServings ?? 1.0)
            : nextServings(shown);
    setState(() {
      if (v == null) _clearedServings = shown;
      _recipeServings = v;
    });
    docRef.update({'servings': v == null ? null : servingsForStore(v)});
    if (v != null && _autoScale && ingredients.isNotEmpty && v != _amountsServings) {
      _applyScale(v);
    }
  }

  Future<void> _applyScale(double target) async {
    final factor = target / _amountsServings;
    final batch = firestore.batch();
    for (final ing in ingredients) {
      final raw = ing['quantity'];
      if (raw == null) continue;
      final q = Map<String, dynamic>.from(raw as Map);
      if (q.isEmpty) continue;
      final scaled =
      q.map((k, v) => MapEntry(k, (v as num).toDouble() * factor));
      batch.update(ingredientsRef.doc(ing['id'] as String), {'quantity': scaled});
    }
    await batch.commit();
    _amountsServings = target;
  }

  Future<void> _clearIngredients() async {
    final batch = firestore.batch();
    for (final ing in ingredients) {
      batch.delete(ingredientsRef.doc(ing['id'] as String));
    }
    await batch.commit();
  }

  void _clearSteps() {
    setState(() {
      steps = [''];
      _setStepControllers(const ['']);
      // Nothing here came from the stored array any more.
      _stepOrigins = <int?>[null];
    });
  }

  // ── ingredient mutations ──────────────────────────────────────────────────

  void _addIngredient() {
    IngredientSearchSheet.show(
      context,
      targetRef: ingredientsRef,
      lang: lang,
      hintText: l10n.recipeAddIngredientHint,
    );
  }

  Future<void> _removeIngredient(String docId) =>
      ingredientsRef.doc(docId).delete();

  void _openQuantityEditor(Map<String, dynamic> ing) {
    final q = readQuantity(ing['quantity']);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => QuantityEditor(
        initialUnitId: q?.unitId ?? kDefaultUnitId,
        initialQty: q?.qty ?? 0,
        lang: lang,
        onChanged: (unitId, qty) => ingredientsRef
            .doc(ing['id'] as String)
            .update({'quantity': qty == null ? null : {unitId: qty.toDouble()}}),
      ),
    );
  }

  // ── image upload ──────────────────────────────────────────────────────────

  Future<void> _pickAndUploadImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return;
    // Show shimmer immediately — before the upload even starts.
    setState(() => _uploadingCount++);
    try {
      final ref = FirebaseStorage.instance.ref().child(
          'groups/${widget.groupId}/recipes/$recipeId/${DateTime.now().millisecondsSinceEpoch}');
      await ref.putFile(File(image.path));
      await docRef.update({
        'images': FieldValue.arrayUnion([ref.fullPath]),
      });
      await _loadRecipe();
    } finally {
      if (mounted) setState(() => _uploadingCount--);
    }
  }

  // ── AI: image enhance / generate ─────────────────────────────────────────

  bool _isAiImage(String path) => path.split('/').last.startsWith('ai_');

  Map<String, dynamic> _buildRecipeContext() {
    return {
      'lang': lang,
      'name': nameController?.text ?? recipeData?['name'] ?? '',
      'description': descriptionController?.text ?? recipeData?['description'] ?? '',
      'tags': tagsController?.text
          .split('#')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList() ??
          tags,
      'steps': stepsControllers
          ?.map((c) => c.text.trim())
          .where((s) => s.isNotEmpty)
          .toList() ??
          steps,
      'images': images,
      'servings': _recipeServings == null ? null : servingsForStore(_recipeServings!),
      'ingredients': ingredients
          .map((ing) => {
        'name': ing['displayName'] ?? ing['ingredientId'] ?? '',
        'description': ing['description'] ?? '',
        'quantity': ing['quantity'],
      })
          .toList(),
    };
  }

  Future<void> _enhanceImage(String path) async {
    setState(() => _enhancing.add(path));
    try {
      final res = await _functions.httpsCallable('recipesEnhancement-enhanceRecipeImage').call({
        ..._buildRecipeContext(),
        'groupId': widget.groupId,
        'recipeId': recipeId,
        'imagePath': path,
      });
      final newPath = (res.data as Map)['path'] as String;
      await docRef.update({
        'images': FieldValue.arrayUnion([newPath]),
      });
      await _loadRecipe();
    } catch (e) {
      _snack(aiLimitMessage(e) ?? l10n.recipeEnhanceImageFailed);
    } finally {
      if (mounted) setState(() => _enhancing.remove(path));
    }
  }

  /// Rotates the image at [path] 90° clockwise. The rotation runs off the main
  /// thread from the already-cached file (no download) and a rotated preview
  /// shows immediately via a [RotatedBox] in the tile. Tapping again before the
  /// upload finishes accumulates another quarter turn, cancels the pending
  /// upload and restarts from the new angle. Once an upload completes the new
  /// bytes (seeded into the cache) swap in and the old file/doc entry are
  /// replaced in place.
  Future<void> _rotateImage(String path) async {
    final turns = ((_rotating[path] ?? 0) + 1) % 4;
    final gen = (_rotateGen[path] ?? 0) + 1;
    _rotateGen[path] = gen;
    _rotateUpload.remove(path)?.cancel();
    setState(() => _rotating[path] = turns);

    try {
      // A full turn is back to the original orientation — nothing to persist.
      if (turns == 0) return;

      final file = StorageImageCache.instance.resolvedFile(path, null) ??
          await StorageImageCache.instance.getFile(path);
      final bytes = await compute(
        _rotateImageBytes,
        _RotateJob(await file.readAsBytes(),
            path.toLowerCase().endsWith('.png'), turns),
      );
      if (_rotateGen[path] != gen) return; // superseded by a newer tap

      final newRef = FirebaseStorage.instance.ref().child(
          'groups/${widget.groupId}/recipes/$recipeId/${DateTime.now().millisecondsSinceEpoch}');
      await StorageImageCache.instance.seed(newRef.fullPath, bytes);

      final task = newRef.putData(bytes);
      _rotateUpload[path] = task;
      await task;
      if (_rotateGen[path] != gen) {
        // A newer rotation won the race; drop the file we just uploaded.
        newRef.delete().catchError((_) {});
        return;
      }

      final idx = images.indexOf(path);
      if (mounted) {
        setState(() {
          if (idx == -1) {
            images.add(newRef.fullPath);
          } else {
            images[idx] = newRef.fullPath;
          }
        });
      }

      // Replace the old path with the new one *in place* inside a transaction:
      // arrayUnion/arrayRemove would move the rotated image to the end of the
      // list, and a plain overwrite would race with any concurrent image edit.
      // The transaction keeps the image at its current position and stays safe
      // against concurrent writes.
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        final current = List<String>.from(snap.data()?['images'] ?? const []);
        final i = current.indexOf(path);
        if (i == -1) {
          current.add(newRef.fullPath);
        } else {
          current[i] = newRef.fullPath;
        }
        tx.update(docRef, {'images': current});
      });
      await FirebaseStorage.instance.ref().child(path).delete();
    } catch (e) {
      // A cancelled upload (from a re-tap) throws here — stay quiet for those.
      if (_rotateGen[path] == gen) _snack(l10n.recipeRotateImageFailed);
    } finally {
      if (_rotateGen[path] == gen) {
        _rotateGen.remove(path);
        _rotateUpload.remove(path);
        if (mounted) setState(() => _rotating.remove(path));
      }
    }
  }

  Future<void> _generateImageWithAI() async {
    setState(() => _generatingImage = true);
    try {
      await _functions.httpsCallable('recipesEnhancement-generateRecipeImage').call({
        ..._buildRecipeContext(),
        'groupId': widget.groupId,
        'recipeId': recipeId,
      });
      await _loadRecipe();
    } catch (e) {
      _snack(aiLimitMessage(e) ?? l10n.recipeGenerateImageFailed);
    } finally {
      if (mounted) setState(() => _generatingImage = false);
    }
  }

  // ── AI: the whole recipe from its name ─────────────────────────────────────

  /// Nothing in the recipe yet but at most a name: no description, tags,
  /// steps, ingredients or pictures. Such a recipe offers "Create with AI".
  bool _hasNoContent() {
    final desc = descriptionController?.text.trim() ?? '';
    final hasSteps = stepsControllers?.any((c) => c.text.trim().isNotEmpty) ?? false;
    final hasTags = tagsController?.text.split('#').any((t) => t.trim().isNotEmpty) ?? false;
    return desc.isEmpty && !hasSteps && !hasTags && ingredients.isEmpty && images.isEmpty;
  }

  bool get _showGenerateFromName =>
      widget.offerAiGeneration &&
      !_isPreview &&
      !_isGenerating &&
      _ingredientsLoaded &&
      widget.access.canGenerateRecipes &&
      AiFeatureSettings.generationEnabled.value &&
      _hasNoContent();

  /// Writes the whole recipe from its name, the same generation as "Create
  /// with AI" in the new-recipe menu, into this recipe. The parts shimmer and
  /// fill in as they arrive, like a recipe created that way.
  Future<void> _generateFromName() async {
    final name = (edit ? nameController?.text : recipeData?['name'])?.toString().trim() ?? '';
    if (name.length < 3) {
      _snack(name.isEmpty ? l10n.recipeGenerateNeedsName : l10n.recipeCreateTooShort);
      if (!edit) setState(() => edit = true);
      return;
    }
    if (!widget.access.hasGenerationQuota) {
      _snack(l10n.aiLimitReachedShort);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      // Nothing to save: the recipe is empty, and the name goes in as the prompt.
      edit = false;
      _awaitingGenerationStart = true;
      _pending = {'title', 'steps', 'ingredients', 'image'};
    });
    _docSub ??= docRef.snapshots().listen(
          _onDocSnap,
          onError: (Object e) => debugPrint('Recipe doc listener error: $e'),
        );
    try {
      await _functions
          .httpsCallable('recipes-generateRecipeStaged',
              options: HttpsCallableOptions(timeout: kRecipeGenerationTimeout))
          .call(<String, dynamic>{
        'groupId': widget.groupId,
        'recipeId': recipeId,
        'source': 'name',
        'prompt': name,
        'lang': LanguageService.instance.code.value,
      });
    } catch (e) {
      if (!mounted) return;
      // Refused before it started (no quota left, offline): nothing will
      // arrive, so stop the shimmers. A failure later on is reported by the
      // document itself (generationError).
      if (_awaitingGenerationStart) {
        _awaitingGenerationStart = false;
        _docSub?.cancel();
        _docSub = null;
        setState(() => _pending = {});
      }
      _snack(aiLimitMessage(e) ?? l10n.recipeGenerationUnfinished);
    }
  }

  Widget _generateFromNameButton() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _generateFromName,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              textStyle: theme.textTheme.titleMedium,
            ),
            icon: const Icon(Icons.auto_awesome, size: 24),
            label: Text(l10n.recipeCreateWithAi),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.recipeGenerateFromNameHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ── AI: ingredients / steps ───────────────────────────────────────────────

  Future<void> _generateIngredients() async {
    setState(() => _loadingIngredients = true);
    try {
      await _functions.httpsCallable('recipesEnhancement-generateRecipeIngredients').call({
        ..._buildRecipeContext(),
        'groupId': widget.groupId,
        'recipeId': recipeId,
      });
    } catch (e) {
      _snack(aiLimitMessage(e) ?? l10n.recipeGenerateIngredientsFailed);
    } finally {
      if (mounted) setState(() => _loadingIngredients = false);
    }
  }

  Future<void> _generateSteps() async {
    setState(() => _loadingSteps = true);
    try {
      await _functions.httpsCallable('recipesEnhancement-generateRecipeSteps').call({
        ..._buildRecipeContext(),
        'groupId': widget.groupId,
        'recipeId': recipeId,
      });
      await _reloadStepsOnly();
    } catch (e) {
      _snack(aiLimitMessage(e) ?? l10n.recipeGenerateStepsFailed);
    } finally {
      if (mounted) setState(() => _loadingSteps = false);
    }
  }

  bool _isRecipeEmpty() {
    final name = nameController?.text.trim() ?? '';
    final desc = descriptionController?.text.trim() ?? '';
    final hasSteps = stepsControllers?.any((c) => c.text.trim().isNotEmpty) ?? false;
    final hasTags = tagsController?.text
            .split('#')
            .map((t) => t.trim())
            .any((t) => t.isNotEmpty) ??
        false;
    return name.isEmpty && desc.isEmpty && !hasSteps && !hasTags && ingredients.isEmpty && images.isEmpty;
  }

  /// Builds the text half of a save, aimed at whichever language copy the
  /// editor was actually showing.
  ///
  /// A generated recipe stores an English base plus `translations[lang]`, and
  /// the page displays the translation (see [localizeRecipeData]). Writing the
  /// edits to the base alone therefore looked like they were dropped — the
  /// base changed, but the translation that gets read back did not. Reordering
  /// made that obvious, since untranslated recipes saved fine and translated
  /// ones snapped back.
  ///
  /// So: edits go to the translation when there is one, and the base `steps`
  /// are permuted with the same move (via [origins]) so both languages keep
  /// the same order. Base *text* stays as-is — it is English, and there is
  /// nothing here to translate it with.
  Map<String, Object?> _editedTextUpdate({
    required String name,
    required String description,
    required List<String> tags,
    required List<String> steps,
    required List<int?> origins,
  }) {
    final translations = _rawRecipeData?['translations'] as Map?;
    final editingTranslation = lang != 'en' && translations?[lang] != null;
    if (!editingTranslation) {
      return {
        'name': name,
        'description': description,
        'tags': tags,
        'steps': steps,
      };
    }
    final baseSteps = List<String>.from(_rawRecipeData?['steps'] ?? const []);
    final reorderedBase = <String>[];
    for (var i = 0; i < steps.length; i++) {
      final origin = origins[i];
      // A step the user added has no English counterpart, so the base gets the
      // text as typed.
      reorderedBase.add(origin != null && origin < baseSteps.length
          ? baseSteps[origin]
          : steps[i]);
    }
    return {
      'translations.$lang.name': name,
      'translations.$lang.description': description,
      'translations.$lang.tags': tags,
      'translations.$lang.steps': steps,
      'steps': reorderedBase,
    };
  }

  Future<void> _saveAndExit() async {
    var name = nameController!.text.trim();
    if (name.isEmpty) name = l10n.recipeNew;

    // Drop blank rows, keeping each surviving step's origin next to it.
    final editedSteps = <String>[];
    final editedOrigins = <int?>[];
    for (var i = 0; i < stepsControllers!.length; i++) {
      final text = stepsControllers![i].text.trim();
      if (text.isEmpty) continue;
      editedSteps.add(text);
      editedOrigins.add(i < _stepOrigins.length ? _stepOrigins[i] : null);
    }

    final update = docRef.update({
      ..._editedTextUpdate(
        name: name,
        description: descriptionController!.text,
        tags: tagsController!.text
            .split('#')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList(),
        steps: editedSteps,
        origins: editedOrigins,
      ),
      'servings': _recipeServings == null ? null : servingsForStore(_recipeServings!),
    });
    if (_isRecipeEmpty()) {
      await update;
      // Routed through the shared helper rather than a bare docRef.delete():
      // _isRecipeEmpty() only sees the locally-loaded ingredient list, so an
      // in-flight AI generation (or the other member) may have written
      // ingredients server-side that would otherwise be orphaned.
      try {
        await deleteGroupRecipe(groupId: widget.groupId, recipeId: recipeId);
        if (mounted) Navigator.of(context).pop();
        return;
      } on FirebaseException catch (e) {
        // Not allowed to delete it: the edit is saved, so leave edit mode
        // below like any other save and keep the empty recipe.
        _snack(e.code == 'permission-denied'
            ? l10n.recipeDeleteNotAllowed
            : l10n.recipeDeleteFailed);
      }
    }
    if (!mounted) return;
    // Opened from a cooking plan: edit mode edits the recipe's own count, so on
    // save carry that count over to the plan as well. Without this the plan's
    // stale override is re-pinned by [_applyData] the moment we leave edit and
    // the just-edited count appears to snap back / be uneditable.
    if (widget.planRef != null && _recipeServings != null) {
      _planServings = _recipeServings;
      widget.planRef!.update({'servings': servingsForStore(_recipeServings!)});
    }
    setState(() {
      edit = false;
      _autoScale = false;
      _amountsServings = _recipeServings ?? kDefaultServings;
    });
    _loadRecipe();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── sharing ────────────────────────────────────────────────────────────────

  /// Flags the recipe as shared (so a non-member can read it via the link),
  /// then opens the OS share sheet with a link that lets someone from another
  /// group preview and save this single recipe. Sharing several recipes in
  /// quick succession surfaces a hint about inviting a recipe viewer instead.
  Future<void> _shareRecipe() async {
    final id = recipeId;
    if (id.isEmpty) return;
    try {
      if (recipeData?['shared'] != true) {
        await docRef.update({'shared': true});
      }
      final link = buildRecipeShareLink(widget.groupId, id);
      final name = (recipeData?['name'] ?? '').toString().trim();
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        text: name.isEmpty
            ? l10n.recipeShareText(link)
            : l10n.recipeShareTextNamed(name, link),
        subject: l10n.recipeShareSubject,
        sharePositionOrigin:
            box != null ? box.localToGlobal(Offset.zero) & box.size : null,
      ));
    } catch (_) {
      _snack(l10n.recipeShareFailed);
      return;
    }
    if (await RecipeShareEducation.recordShareAndShouldEducate() && mounted) {
      _showRecipeViewerEducation();
    }
  }

  /// Opens the OS share sheet with a link to this public recipe, letting anyone
  /// with the app preview and save it into their own recipes. Public recipes are
  /// already readable, so no document flag is written.
  Future<void> _sharePublicRecipe() async {
    final id = _publicId;
    if (id == null || id.isEmpty) return;
    final link = buildPublicRecipeShareLink(id);
    final name = (recipeData?['name'] ?? '').toString().trim();
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: name.isEmpty
          ? l10n.recipeShareText(link)
          : l10n.recipeShareTextNamed(name, link),
      subject: l10n.recipeShareSubject,
      sharePositionOrigin:
          box != null ? box.localToGlobal(Offset.zero) & box.size : null,
    ));
  }

  /// Explains that a recipe viewer can be invited to the whole group instead of
  /// sharing recipes one at a time, and offers to send a viewer invite. Stays
  /// hidden for a long cooldown once dismissed.
  void _showRecipeViewerEducation() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.menu_book_outlined),
        title: Text(l10n.recipeViewerEduTitle),
        content: Text(l10n.recipeViewerEduBody),
        actions: [
          TextButton(
            onPressed: () {
              RecipeShareEducation.markDismissed();
              Navigator.of(ctx).pop();
            },
            child: Text(l10n.commonNotNow),
          ),
          FilledButton(
            onPressed: () {
              RecipeShareEducation.markDismissed();
              Navigator.of(ctx).pop();
              shareRecipeViewerInvite(context, widget.groupId);
            },
            child: Text(l10n.recipeViewerEduInvite),
          ),
        ],
      ),
    );
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (recipeData == null) {
      return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
    }

    final bool hasIngredients = ingredients.isNotEmpty;
    final bool hasSteps = steps.any((s) => s.isNotEmpty);
    final showIngredients = edit || hasIngredients || _pending.contains('ingredients');
    final showSteps = edit || hasSteps || _pending.contains('steps');

    return PopScope(
      canPop: !edit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && edit) {
          _saveAndExit();
        }
      },
      child: Scaffold(
      bottomNavigationBar: _isPreview
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveToOwnRecipes,
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bookmark_add_outlined),
                    label: Text(
                      _isSharedPreview && _destGroupName != null
                          ? l10n.recipeSaveToGroup(_destGroupName!)
                          : l10n.recipeSaveToOwn,
                    ),
                  ),
                ),
              ),
            )
          : null,
      appBar: AppBar(
        leading: edit
            ? IconButton(
                icon: const Icon(Icons.check),
                onPressed: _saveAndExit,
              )
            : null,
        actions: [
          if (_isPublicPreview)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: l10n.recipeShare,
              onPressed: _sharePublicRecipe,
            ),
          if (_isPublicPreview && widget.canEditPublicRecipes)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  icon: Icon(Icons.delete, color: Theme.of(ctx).colorScheme.error),
                  title: Text(l10n.recipeDeletePublicTitle),
                  content: Text(l10n.recipeDeletePublicBody),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(l10n.commonCancel)),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(ctx).colorScheme.error),
                      onPressed: () async {
                        final dialog = Navigator.of(ctx);
                        final page = Navigator.of(context);
                        await deletePublicRecipe(publicRecipeId: _publicId!);
                        dialog.pop();
                        page.pop();
                      },
                      child: Text(l10n.commonDelete),
                    ),
                  ],
                ),
              ),
            ),
          if (!_isPreview)
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                icon: Icon(Icons.delete, color: Theme.of(ctx).colorScheme.error),
                title: Text(l10n.recipeDeleteTitle),
                content: Text(l10n.recipeDeleteBody),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(l10n.commonCancel)),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(ctx).colorScheme.error),
                    onPressed: () async {
                      final dialog = Navigator.of(ctx);
                      final page = Navigator.of(context);
                      try {
                        await deleteGroupRecipe(
                          groupId: widget.groupId,
                          recipeId: recipeId,
                        );
                      } catch (e) {
                        if (kDebugMode) print('Recipe delete failed: $e');
                        dialog.pop();
                        // Refused by the rules: the admin switched off
                        // "Members can delete recipes" and this isn't ours.
                        _snack(e is FirebaseException && e.code == 'permission-denied'
                            ? l10n.recipeDeleteNotAllowed
                            : l10n.recipeDeleteFailed);
                        return;
                      }
                      dialog.pop();
                      page.pop();
                    },
                    child: Text(l10n.commonDelete),
                  ),
                ],
              ),
            ),
          ),
          if (!edit && !_isGenerating && !_isPreview)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: l10n.recipeShare,
              onPressed: _shareRecipe,
            ),
          if (!edit && !_isGenerating && !_isPreview)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                // Editing acts on the recipe, so its own count is shown (see
                // [_shownServings]), and the amounts are for that count.
                setState(() {
                  edit = true;
                  _autoScale = false;
                  _amountsServings = _recipeServings ?? kDefaultServings;
                });
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Images ──────────────────────────────────────────────────
            if (edit ||
                images.isNotEmpty ||
                _pending.contains('image') ||
                _generatingImage)
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.3,
                child: edit
                    ? _editImageCarousel()
                    : (images.isEmpty &&
                            (_pending.contains('image') || _generatingImage))
                        ? _generatingImagePlaceholder()
                        : _viewImageCarousel(),
              ),

            const SizedBox(height: 16),

            // ── Title ────────────────────────────────────────────────────
            edit
                ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(inputDecorationTheme: const InputDecorationTheme()),
                child: TextField(
                  controller: nameController,
                  style: Theme.of(context).textTheme.headlineMedium,
                  decoration: InputDecoration(
                    hintText: l10n.recipeNameHint,
                    isDense: true,
                    contentPadding: EdgeInsets.only(bottom: 4),
                  ),
                ),
              ),
            )
                : (_pending.contains('title') &&
                        (recipeData?['name'] ?? '').toString().isEmpty)
                    ? _titleShimmer()
                    : Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                recipeData?['name'] ?? 'Unnamed Recipe',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),

            if (attribution != null && attribution!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(Icons.link, size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: _AttributionText(attribution!)),
                  ],
                ),
              ),

            // ── Tags + times ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  edit
                      ? Theme(
                          data: Theme.of(context).copyWith(
                              inputDecorationTheme:
                                  const InputDecorationTheme()),
                          child: TextField(
                            controller: tagsController,
                            style: Theme.of(context).textTheme.bodyMedium,
                            decoration: InputDecoration(
                              hintText: l10n.recipeTagsHint,
                              isDense: true,
                            ),
                          ),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            // Diet-recognized chips (icons) always lead, then
                            // the rest of the plain tags.
                            ...tags.where((t) => dietaryTagIcon(t) != null).map(_buildTagChip),
                            ..._dietaryChipsToShow.map(_buildTagChip),
                            ...tags.where((t) => dietaryTagIcon(t) == null).map(_buildTagChip),
                          ],
                        ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _timeTile(Icons.schedule, totalHour, totalMinute, 'time'),
                      _timeTile(Icons.blender, prepHour, prepMinute, 'preparationTime'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── An empty recipe can still be written by the AI ──────────
            if (_showGenerateFromName) _generateFromNameButton(),

            // ── Ingredients + servings, then steps (each hidden in view mode
            //    when empty). Side by side on a wide screen.
            if (MediaQuery.sizeOf(context).width >= 840 && showIngredients && showSteps)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _ingredientsSection()),
                  Expanded(child: _stepsSection()),
                ],
              )
            else ...[
              if (showIngredients) _ingredientsSection(),
              if (showIngredients) const SizedBox(height: 20),
              if (showSteps) _stepsSection(),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
      ),
    );
  }

  // ── image carousels ───────────────────────────────────────────────────────
  Widget _viewImageCarousel() {
    final cacheWidth =
        (MediaQuery.of(context).size.width * MediaQuery.of(context).devicePixelRatio)
            .round();
    // An AI generation started in edit mode keeps running after the user
    // leaves edit mode, so the view carousel carries the same shimmer as a
    // trailing page until the new image lands.
    return PageView.builder(
      controller: _imageController,
      itemCount: images.length + (_generatingImage ? 1 : 0),
      itemBuilder: (context, index) => index >= images.length
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: _Shimmer(
                  child: Container(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
            )
          : GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                _FullscreenImagePage(paths: images, initialIndex: index),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: StorageImage(
              storagePath: images[index],
              fit: BoxFit.cover,
              memCacheWidth: cacheWidth,
            ),
          ),
        ),
      ),
    );
  }

  Widget _editImageCarousel() {
    return ReorderableListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onReorderItem: (oldIdx, newIdx) {
        images.insert(newIdx, images.removeAt(oldIdx));
        docRef.update({'images': images});
        setState(() {});
      },
      footer: _editImageFooter(),
      children: [
        // Real images
        ...images.map(_editImageTile),
        // One shimmer per in-flight upload
        for (int i = 0; i < _uploadingCount; i++)
          _shimmerImageTile(ValueKey('upload_$i')),
        // One shimmer per in-flight enhance
        for (final path in _enhancing)
          _shimmerImageTile(ValueKey('enhancing_$path')),
        // One shimmer while AI is generating
        if (_generatingImage)
          _shimmerImageTile(const ValueKey('generating')),
      ],
    );
  }

  /// Footer for the edit carousel: "add photo" always, "generate with AI"
  /// below it when image generation is available. Buttons are stacked vertically and share the
  /// same width as an image tile so the list feels uniform.
  Widget _editImageFooter() {
    final cs = Theme.of(context).colorScheme;
    final tileWidth = MediaQuery.of(context).size.width * 0.4;

    ButtonStyle tileButtonStyle(Color bg) => ElevatedButton.styleFrom(
      elevation: 0,
      backgroundColor: bg,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      minimumSize: const Size(double.infinity, 0),
      padding: EdgeInsets.zero,
    );

    return SizedBox(
      width: tileWidth,
      height: double.infinity,
      child: Column(
        children: [
          Expanded(
            child: ElevatedButton(
              style: tileButtonStyle(cs.primaryContainer),
              onPressed: _pickAndUploadImage,
              child: const Icon(Icons.add_a_photo),
            ),
          ),
          if (widget.access.canGenerateImage && AiFeatureSettings.generationEnabled.value) ...[
            const SizedBox(height: 4),
            Expanded(
              child: ElevatedButton(
                style: tileButtonStyle(cs.secondaryContainer),
                onPressed:
                _generatingImage ? null : _generateImageWithAI,
                child: Icon(Icons.auto_awesome,
                    color: _generatingImage
                        ? cs.onSurface.withValues(alpha: 0.38)
                        : null),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── ingredients section ───────────────────────────────────────────────────

  Widget _ingredientsSection() {
    final cs = Theme.of(context).colorScheme;
    final shown = _shownServings;
    final isPlanView = widget.planRef != null;
    final showScaleButton = edit &&
        _recipeServings != null &&
        _recipeServings != _amountsServings &&
        !_autoScale &&
        ingredients.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (edit)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(l10n.groupsIngredients,
                      style: Theme.of(context).textTheme.headlineSmall),
                ),
                const Spacer(),
                if (edit &&
                    widget.access.canEnhanceText &&
                    AiFeatureSettings.generationEnabled.value &&
                    !_loadingIngredients)
                  IconButton(
                    icon: const Icon(Icons.auto_awesome),
                    tooltip: l10n.recipeGenerateWithAi,
                    onPressed: _generateIngredients,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                if (edit && ingredients.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.delete_sweep),
                    tooltip: l10n.recipeClearAll,
                    onPressed: _clearIngredients,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
              ],
            ),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: cs.surfaceContainerLow,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Servings ─────────────────────────────────────────────
                // Edit mode always shows the stepper so a count can be added or
                // cleared ("–" means no/unknown count). View mode shows it only
                // once the count is known and set — hidden while the recipe is
                // still generating (servings arrive with the title) and when the
                // recipe has no meaningful serving count.
                if (edit || isPlanView)
                // Edit mode (or a plan view): stepper + optional scale button.
                // In a plan view the stepper adjusts the plan's own count and
                // the amounts below rescale live; the scale-to-recipe button
                // stays edit-only (see [showScaleButton]).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.restaurant_menu),
                            const SizedBox(width: 12),
                            Text(l10n.recipeServings,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium),
                            const Spacer(),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.remove),
                              // Steps down the ladder; past 0.25 it clears the
                              // count to "–". Disabled once already cleared.
                              onPressed: shown == null
                                  ? null
                                  : () => _stepServings(up: false),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              child: Text(
                                  shown == null ? "–" : formatServings(shown),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge),
                            ),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.add),
                              // From "–", plus starts the count at 1.
                              onPressed: () => _stepServings(up: true),
                            ),
                          ],
                        ),
                        if (showScaleButton)
                          Padding(
                            padding: const EdgeInsets.only(
                                top: 8, right: 8),
                            child: FilledButton.tonalIcon(
                              icon: const Icon(Icons.straighten),
                              label: Text(
                                  l10n.recipeScaleTo(formatServings(_recipeServings!))),
                              onPressed: () async {
                                await _applyScale(_recipeServings!);
                                if (mounted) setState(() => _autoScale = true);
                              },
                            ),
                          ),
                      ],
                    ),
                  )
                else if (_recipeServings != null && !_pending.contains('title'))
                // View mode: "🍽 2 Servings" as a ListTile
                  ListTile(
                    leading: const Icon(Icons.restaurant_menu),
                    title: Text(
                      l10n.recipeServingsCount(_recipeServings!, formatServings(_recipeServings!)),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),

                // ── Ingredient list ──────────────────────────────────────
                if (_loadingIngredients || _pending.contains('ingredients'))
                  _skeletonInCard(3)
                else if (ingredients.isNotEmpty) ...[
                  // Only draw the divider if a servings row was actually
                  // rendered above it (view mode hides that row when there's
                  // no known serving count).
                  if (edit ||
                      isPlanView ||
                      (_recipeServings != null && !_pending.contains('title')))
                    Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: cs.outlineVariant),
                  for (int i = 0; i < ingredients.length; i++)
                    _RecipeIngredientTile(
                      key: ValueKey(ingredients[i]['id']),
                      ing: ingredients[i],
                      lang: lang,
                      editMode: edit,
                      // A plan view shows the amounts scaled to the plan's
                      // count. Elsewhere they are shown as stored (edit mode
                      // ignores the scale anyway).
                      scale: isPlanView && !edit ? shown! / _amountsServings : 1.0,
                      onQuantityTap: () =>
                          _openQuantityEditor(ingredients[i]),
                      onRemove: () => _removeIngredient(
                          ingredients[i]['id'] as String),
                      onDescriptionSave: (desc) => ingredientsRef
                          .doc(ingredients[i]['id'] as String)
                          .update({'description': desc}),
                    ),
                ],

                // ── Add ingredient row (edit) ────────────────────────────
                if (edit) ...[
                  Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: cs.outlineVariant),
                  ListTile(
                    leading: Icon(Icons.add, color: cs.primary),
                    title: Text(l10n.recipeAddIngredient,
                        style: TextStyle(color: cs.primary)),
                    onTap: _addIngredient,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── steps section ─────────────────────────────────────────────────────────

  Widget _stepsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (edit)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
            child: Row(
              children: [
                Text(l10n.recipeSteps,
                    style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                if (edit &&
                    widget.access.canEnhanceText &&
                    AiFeatureSettings.generationEnabled.value &&
                    !_loadingSteps)
                  IconButton(
                    icon: const Icon(Icons.auto_awesome),
                    tooltip: l10n.recipeGenerateWithAi,
                    onPressed: _generateSteps,
                  ),
                if (edit && steps.any((s) => s.isNotEmpty))
                  IconButton(
                    icon: const Icon(Icons.delete_sweep),
                    tooltip: l10n.recipeClearAll,
                    onPressed: _clearSteps,
                  ),
              ],
            ),
          ),
        if (_loadingSteps || _pending.contains('steps'))
          _skeleton(3)
        else ...[
          if (edit) _reorderableStepFields(),
          if (!edit)
            for (var (index, step) in steps.indexed)
              if (step.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor:
                            Theme.of(context).colorScheme.primaryContainer,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(step,
                              style: Theme.of(context).textTheme.bodyMedium)),
                    ],
                  ),
                ),
          if (edit)
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 4),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    steps.add('');
                    stepsControllers!.add(TextEditingController());
                    _stepOrigins = [..._stepOrigins, null];
                  }),
                  child: Text(l10n.recipeAddStep),
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// The editable step fields, reorderable by holding the number avatar.
  ///
  /// Deliberately understated: there is no drag handle column, since a step's
  /// number already reads as "this one is third". Only that avatar starts a
  /// drag (after a long-press), so dragging never fights the text fields, and
  /// the list looks exactly like the plain one it replaced.
  Widget _reorderableStepFields() {
    final controllers = stepsControllers!;
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: controllers.length,
      onReorderItem: (oldIdx, newIdx) {
        setState(() {
          controllers.insert(newIdx, controllers.removeAt(oldIdx));
          // [steps] mirrors the controllers (it drives the view-mode list and
          // the "clear all" button), so it has to move in lockstep.
          if (steps.length == controllers.length) {
            steps.insert(newIdx, steps.removeAt(oldIdx));
          }
          if (_stepOrigins.length == controllers.length) {
            final origins = [..._stepOrigins];
            origins.insert(newIdx, origins.removeAt(oldIdx));
            _stepOrigins = origins;
          }
        });
      },
      itemBuilder: (context, index) => Padding(
        // ObjectKey over the controller: index keys would swap the text back
        // as soon as the list reorders.
        key: ObjectKey(controllers[index]),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ReorderableDelayedDragStartListener(
                index: index,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controllers[index],
                maxLines: null,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── component helpers ─────────────────────────────────────────────────────

  /// Picks which of [dietary]'s standard diet labels to show as chips: the
  /// ones the signed-in user has selected for themselves, plus the strongest
  /// of vegan/vegetarian/pescatarian the recipe satisfies (shown regardless
  /// of the user's own preferences). Keeps the recipe's own casing. Skips any
  /// diet already represented among the regular [tags] (matched by icon, not
  /// text, so e.g. a "Vegetarisch" tag also suppresses the "Vegetarian" chip)
  /// so the same diet never shows up twice.
  List<String> get _dietaryChipsToShow {
    if (dietary.isEmpty) return const [];
    final tagIcons = tags.map(dietaryTagIcon).whereType<IconData>().toSet();
    final chips = <String, String>{}; // lowercase -> original casing
    void addIfPresent(String label) {
      for (final d in dietary) {
        if (d.toLowerCase() == label.toLowerCase()) {
          if (tagIcons.contains(dietaryTagIcon(d))) return;
          chips[d.toLowerCase()] = d;
          return;
        }
      }
    }

    for (final pref in _userDietaryPrefs) {
      addIfPresent(pref);
    }
    for (final primary in kPrimaryDietOrder) {
      if (dietary.any((d) => d.toLowerCase() == primary.toLowerCase())) {
        addIfPresent(primary);
        break;
      }
    }
    return chips.values.toList();
  }

  Widget _buildTagChip(String tag) {
    final cs = Theme.of(context).colorScheme;
    final onTap = widget.onTagTap == null ? null : () => widget.onTagTap!(tag);
    final icon = dietaryTagIcon(tag);
    if (icon != null) {
      return GestureDetector(
        onTap: onTap,
        child: Tooltip(
          message: dietaryDisplayLabel(tag),
          child: Container(
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: cs.onPrimaryContainer),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text(tag,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: cs.onPrimaryContainer)),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        backgroundColor: cs.primaryContainer,
        side: BorderSide.none,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _timeTile(IconData icon, int hour, int minute, String field) {
    return GestureDetector(
      onTap: edit
          ? () async {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: hour, minute: minute),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx)
                .copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
          initialEntryMode: TimePickerEntryMode.inputOnly,
        );
        if (time != null) {
          await docRef.update({field: time.hour * 60 + time.minute});
          _loadRecipe();
        }
      }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon),
            Text(' ${l10n.durationHoursMinutes(hour, minute)}',
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _editImageTile(String imgPath) {
    final isAi = _isAiImage(imgPath);
    final enhancing = _enhancing.contains(imgPath);
    final rotateTurns = _rotating[imgPath];
    final rotating = rotateTurns != null;
    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      key: ValueKey(imgPath),
      width: MediaQuery.of(context).size.width * 0.4,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // While the real rotation is computed and uploaded, show a
              // rotated preview of the current image. Rotating the widget
              // inside the tile's (already tight) box and letting the inner
              // BoxFit.cover fill the swapped constraints yields exactly the
              // same crop the actually-rotated file will have once it swaps in.
              rotating
                  ? RotatedBox(
                      quarterTurns: rotateTurns,
                      child: StorageImage(
                          storagePath: imgPath, fit: BoxFit.cover),
                    )
                  : StorageImage(storagePath: imgPath, fit: BoxFit.cover),

              // Top-right: [enhance?]  [delete]
              // Both are plain IconButton — same style as the original delete
              // button: no background, just the coloured icon on the image.
              Align(
                alignment: Alignment.topRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.access.canEnhanceImage &&
                        AiFeatureSettings.generationEnabled.value &&
                        !isAi &&
                        !enhancing &&
                        !rotating)
                      IconButton(
                        icon: Icon(Icons.auto_awesome,
                            color: cs.primary),
                        onPressed: () => _enhanceImage(imgPath),
                        tooltip: l10n.recipeEnhanceWithAi,
                      ),
                    IconButton(
                      icon: Icon(Icons.rotate_right, color: cs.primary),
                      onPressed: () => _rotateImage(imgPath),
                      tooltip: l10n.recipeRotate,
                    ),
                    IconButton(
                      icon: Icon(Icons.cancel, color: cs.error),
                      onPressed: enhancing || rotating
                          ? null
                          : () {
                        docRef.update({
                          'images': FieldValue.arrayRemove([imgPath])
                        });
                        FirebaseStorage.instance
                            .ref()
                            .child(imgPath)
                            .delete();
                        _loadRecipe();
                      },
                    ),
                  ],
                ),
              ),

              // Bottom-left: AI badge on AI-generated images
              if (isAi)
                const Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: _AiBadge(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// A shimmer tile the same size as a real image tile, used as a placeholder
  /// while an image is uploading or being AI-generated.
  Widget _shimmerImageTile(Key key) {
    return SizedBox(
      key: key,
      width: MediaQuery.of(context).size.width * 0.4,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _Shimmer(
            child: Container(
                color: Theme.of(context).colorScheme.surfaceContainerHighest),
          ),
        ),
      ),
    );
  }

  /// Full-width shimmer standing in for the title while it is generated.
  Widget _titleShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: _Shimmer(
        child: Container(
          height: 28,
          width: MediaQuery.of(context).size.width * 0.6,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  /// Shimmer filling the image area while the recipe image is generated.
  Widget _generatingImagePlaceholder() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: _Shimmer(
          child: Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
      ),
    );
  }

  Widget _skeletonInCard(int rows) {
    return AbsorbPointer(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (int i = 0; i < rows; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 6),
                child: _Shimmer(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _skeleton(int rows) {
    return AbsorbPointer(
      child: Column(
        children: [
          for (int i = 0; i < rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 4),
              child: _Shimmer(
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// Fullscreen image viewer
// =============================================================================

class _FullscreenImagePage extends StatefulWidget {
  const _FullscreenImagePage({
    required this.paths,
    required this.initialIndex,
  });

  final List<String> paths;
  final int initialIndex;

  @override
  State<_FullscreenImagePage> createState() => _FullscreenImagePageState();
}

class _FullscreenImagePageState extends State<_FullscreenImagePage> {
  late final PageController _pageController =
      PageController(initialPage: widget.initialIndex);
  bool _zoomed = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      body: PageView.builder(
        controller: _pageController,
        physics:
            _zoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: widget.paths.length,
        itemBuilder: (_, index) => _ZoomableImage(
          storagePath: widget.paths[index],
          onZoomChanged: (zoomed) {
            if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
          },
        ),
      ),
    );
  }
}

class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({
    required this.storagePath,
    required this.onZoomChanged,
  });

  final String storagePath;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage>
    with SingleTickerProviderStateMixin {
  final TransformationController _controller = TransformationController();
  late final AnimationController _animController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Animation<Matrix4>? _animation;
  TapDownDetails? _doubleTapDetails;

  @override
  void dispose() {
    _animController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTapDown(TapDownDetails details) {
    _doubleTapDetails = details;
  }

  void _animateTo(Matrix4 end) {
    _animation = Matrix4Tween(begin: _controller.value, end: end).animate(
      CurveTween(curve: Curves.easeOut).animate(_animController),
    )
      ..addListener(() => _controller.value = _animation!.value);
    _animController.forward(from: 0);
  }

  void _handleDoubleTap() {
    final position = _doubleTapDetails?.localPosition;
    if (_controller.value != Matrix4.identity()) {
      _animateTo(Matrix4.identity());
      widget.onZoomChanged(false);
    } else if (position != null) {
      final zoomed = Matrix4.identity()
        ..translateByDouble(-position.dx * 2, -position.dy * 2, 0, 1)
        ..scaleByDouble(3.0, 3.0, 3.0, 1);
      _animateTo(zoomed);
      widget.onZoomChanged(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: _handleDoubleTapDown,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: 5,
        onInteractionEnd: (_) {
          widget.onZoomChanged(_controller.value.getMaxScaleOnAxis() > 1.01);
        },
        child: Center(
          child: StorageImage(
            storagePath: widget.storagePath,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Ingredient tile  (no Card — lives inside the shared ingredients card)
// =============================================================================

class _RecipeIngredientTile extends StatefulWidget {
  const _RecipeIngredientTile({
    super.key,
    required this.ing,
    required this.lang,
    required this.editMode,
    required this.onQuantityTap,
    required this.onRemove,
    required this.onDescriptionSave,
    this.scale = 1.0,
  });

  final Map<String, dynamic> ing;
  final String lang;
  final bool editMode;

  /// View-mode multiplier for the displayed amount (used to scale a recipe's
  /// base quantities to a cooking plan's serving count). Ignored in edit mode,
  /// where the raw stored quantity is shown and edited.
  final double scale;
  final VoidCallback onQuantityTap;
  final VoidCallback onRemove;
  final void Function(String) onDescriptionSave;

  @override
  State<_RecipeIngredientTile> createState() =>
      _RecipeIngredientTileState();
}

class _RecipeIngredientTileState extends State<_RecipeIngredientTile> {
  late final TextEditingController _descCtrl;
  late final FocusNode _descFocus;

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController(
        text: (widget.ing['description'] as String?) ?? '');
    _descFocus = FocusNode()
      ..addListener(() {
        if (!_descFocus.hasFocus) {
          widget.onDescriptionSave(_descCtrl.text.trim());
        }
      });
  }

  @override
  void didUpdateWidget(_RecipeIngredientTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editMode && !widget.editMode) {
      widget.onDescriptionSave(_descCtrl.text.trim());
    }
  }

  @override
  void dispose() {
    if (widget.editMode) {
      widget.onDescriptionSave(_descCtrl.text.trim());
    }
    _descFocus.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = readQuantity(widget.ing['quantity']);
    final ingId =
    (widget.ing['ingredientId'] ?? kUnknownIngredient).toString();
    final name =
    ((widget.ing['displayName'] as String?)?.isNotEmpty == true
        ? widget.ing['displayName'] as String
        : ingId);
    final description =
    (widget.ing['description'] as String?)?.isNotEmpty == true
        ? widget.ing['description'] as String
        : null;
    // Edit mode edits the raw stored value; view mode scales it to the shown
    // servings (a no-op at scale 1.0).
    final num? displayQty =
        q == null ? null : (widget.editMode ? q.qty : q.qty * widget.scale);
    final qtyLabel = (q == null || displayQty == null)
        ? ''
        : UnitsCache.instance.format(displayQty, q.unitId, widget.lang);

    if (!widget.editMode) {
      return ListTile(
        minVerticalPadding: 8,
        minTileHeight:64,
        leading: Avatar(ingredientId: ingId),
        title: Text(name),
        subtitle: Text(description ?? ''),
        trailing: q == null
            ? null
            : Text(qtyLabel,
                style: Theme.of(context).textTheme.titleMedium),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Avatar(ingredientId: ingId),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: Theme.of(context).textTheme.bodyLarge),
                TextField(
                  controller: _descCtrl,
                  focusNode: _descFocus,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: l10n.recipePrepNoteHint,
                    hintStyle: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withValues(alpha: 0.5)),
                  ),
                ),
              ],
            ),
          ),
          q == null
              ? IconButton(
                  icon: Icon(Icons.add,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  onPressed: widget.onQuantityTap,
                )
              : GestureDetector(
                  onTap: widget.onQuantityTap,
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      qtyLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
          IconButton(
            icon: Icon(Icons.close,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            onPressed: widget.onRemove,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Attribution text with clickable links
// =============================================================================

class _AttributionText extends StatelessWidget {
  const _AttributionText(this.text);
  final String text;

  static final _urlRegex = RegExp(
    r'https?://[^\s]+',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    final linkStyle = style?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      decoration: TextDecoration.underline,
      decorationColor: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    final spans = <InlineSpan>[];
    int last = 0;
    for (final match in _urlRegex.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start), style: style));
      }
      final url = match.group(0)!;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: Text(url, style: linkStyle),
        ),
      ));
      last = match.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: style));
    }

    return Text.rich(TextSpan(children: spans));
  }
}

// =============================================================================
// AI badge
// =============================================================================

class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 14, color: cs.onSecondaryContainer),
          const SizedBox(width: 4),
          Text(l10n.recipeAiBadge,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: cs.onSecondaryContainer)),
        ],
      ),
    );
  }
}

// =============================================================================
// Loading placeholder
// =============================================================================

/// A static shimmering skeleton shaped like [RecipeDetailPage] in its
/// generating state. Pushed the instant a recipe link is shared, before the
/// active group / backing Firestore doc are even known, so something appears
/// on screen right away instead of a blank pause.
class RecipeDetailSkeleton extends StatelessWidget {
  const RecipeDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget shimmerBox({double? height, double? width, double radius = 8}) {
      return _Shimmer(
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: shimmerBox(radius: 28),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: shimmerBox(
                  height: 28, width: MediaQuery.of(context).size.width * 0.6),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: shimmerBox(
                  height: 16, width: MediaQuery.of(context).size.width * 0.4),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 6),
                child: shimmerBox(height: 48),
              ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Shimmer
// =============================================================================

class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.child});
  final Widget child;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            cs.surfaceContainerHighest,
            cs.surfaceContainerLow,
            cs.surfaceContainerHighest,
          ],
          stops: const [0.1, 0.5, 0.9],
          transform: _SlidingGradient(_c.value),
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

class _SlidingGradient extends GradientTransform {
  const _SlidingGradient(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues((t * 2 - 1) * bounds.width, 0, 0);
}