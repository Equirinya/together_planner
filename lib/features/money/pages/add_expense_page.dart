import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:couple_planner/core/widgets/storage_image.dart';
import 'package:couple_planner/features/money/money_context.dart';
import 'package:couple_planner/features/money/models/money_category.dart';
import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/split_mode.dart';
import 'package:couple_planner/features/money/services/split_calculator.dart';
import 'package:couple_planner/features/money/widgets/money_ui.dart';
import 'package:couple_planner/core/widgets/readable_width.dart';
import 'package:couple_planner/core/language.dart';

/// Create or edit one expense.
///
/// The screen is deliberately a plain scrolling form of stock Material
/// widgets. The only real logic is keeping four things in agreement: the
/// amount, who paid it, who it is split between, and the numbers the chosen
/// split mode needs. Everything else — the rounding, the validation messages —
/// comes from `split_calculator.dart`, so the form never does money maths of
/// its own.
class AddExpensePage extends StatefulWidget {
  const AddExpensePage({super.key, required this.ctx, this.entry});

  final MoneyContext ctx;

  /// The expense being edited, or null when adding a new one.
  final MoneyEntry? entry;

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final _descriptionCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  /// Watched so the category can be guessed from the description the moment
  /// the user moves on, whether by pressing "next" or by tapping the amount.
  final _descriptionFocus = FocusNode();

  /// Set once the user opens the category picker. An explicit choice, even a
  /// choice of "no category", is never overwritten by a guess.
  bool _categoryTouched = false;

  /// So pressing the keyboard's "next" on the description jumps straight to
  /// the amount — the two fields are always filled in together.
  final _amountFocus = FocusNode();

  /// Per-person input for the current split mode.
  final Map<String, TextEditingController> _shareCtrls = {};

  /// Per-person input for a payment split across several payers.
  final Map<String, TextEditingController> _payerCtrls = {};

  late DateTime _date;
  String? _category;
  SplitMode _mode = SplitMode.equal;

  /// Who the expense is split between.
  final Set<String> _selected = {};

  /// Single payer; ignored when [_multiPayer] is on.
  late String _payer;
  bool _multiPayer = false;

  File? _newImage;
  String? _imagePath;
  bool _saving = false;

  /// Whether the user has edited the amount themselves. An expense opened for
  /// editing starts with one filled in, so it counts as touched from the off.
  bool _amountEdited = false;

  /// Set by the first save attempt. From then on the form says what is wrong,
  /// however little has been filled in.
  bool _submitted = false;

  MoneyContext get ctx => widget.ctx;

  bool get _isEdit => widget.entry != null;

  /// Everyone who gets a row. `selectable` alone would silently drop somebody
  /// who was archived (or whose placeholder was claimed) after this expense was
  /// written — their numbers would still count towards the total with no row to
  /// show them.
  List<String> get _people {
    final out = <String>[...ctx.directory.selectable];
    for (final id in [..._selected, ..._payerCtrls.keys, _payer]) {
      if (!out.contains(id)) out.add(id);
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _payer = ctx.myUid;
    _date = entry?.date ?? DateTime.now();

    if (entry != null) {
      _descriptionCtrl.text = entry.description;
      _amountCtrl.text = ctx.format.toInput(entry.amount);
      _noteCtrl.text = entry.note ?? '';
      _category = entry.category;
      _mode = entry.splitMode == SplitMode.settlement ? SplitMode.equal : entry.splitMode;
      _imagePath = entry.imagePath;
      _selected.addAll(entry.owes.keys);
      _multiPayer = entry.paidBy.length > 1;
      _amountEdited = true;
      _payer = entry.paidBy.keys.isEmpty ? ctx.myUid : entry.paidBy.keys.first;
      for (final e in entry.paidBy.entries) {
        _payerCtrls[e.key] = TextEditingController(text: ctx.format.toInput(e.value));
      }
      for (final e in entry.splitInput.entries) {
        _shareCtrls[e.key] = TextEditingController(text: _formatInput(_mode, e.value));
      }
    } else {
      // A member hidden from splitting (possibly you) gets no row on a new
      // expense: they are neither split with nor the default payer.
      final selectable = ctx.directory.selectable;
      if (!selectable.contains(_payer) && selectable.isNotEmpty) {
        _payer = selectable.first;
      }
      _selected.addAll(selectable);
    }
    _amountCtrl.addListener(_onAmountChanged);
    _descriptionFocus.addListener(_onDescriptionFocusChange);
  }

  @override
  void dispose() {
    _descriptionCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _amountFocus.dispose();
    _descriptionFocus.dispose();
    for (final c in _shareCtrls.values) {
      c.dispose();
    }
    for (final c in _payerCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Rebuilds for the live preview of the split, and refills the fields the
  /// user left to the app once they have started distributing.
  void _onAmountChanged() {
    if (_typedShares.isNotEmpty) _fillShares();
    if (_typedPayers.isNotEmpty) _fillPayers();
    setState(() {});
  }

  /// Fills the category in from the description as the user moves on.
  ///
  /// On losing focus rather than on every keystroke: guessing while somebody
  /// is still typing means the chip flickers between categories as the word
  /// grows. It only ever fills an empty category, and never once the user has
  /// been in the picker themselves.
  void _onDescriptionFocusChange() {
    if (_descriptionFocus.hasFocus || !mounted) return;
    if (_categoryTouched || _category != null) return;
    final guess = guessMoneyCategory(_descriptionCtrl.text);
    if (guess != null) setState(() => _category = guess);
  }

  // ── derived ───────────────────────────────────────────────────────────────

  int get _amount => ctx.format.parse(_amountCtrl.text) ?? 0;

  String _formatInput(SplitMode mode, num value) {
    switch (mode) {
      case SplitMode.percent:
        return (value / 100).toStringAsFixed(2);
      case SplitMode.exact:
      case SplitMode.adjustment:
        return ctx.format.toInput(value.round());
      default:
        return formatShareCount(value);
    }
  }

  /// The raw per-person numbers the current mode needs, read out of the form.
  Map<String, num> get _splitInput {
    final out = <String, num>{};
    for (final id in _selected) {
      switch (_mode) {
        case SplitMode.equal:
          out[id] = 1;
        case SplitMode.shares:
          out[id] =
              double.tryParse(_ctrlFor(id).text.trim().replaceAll(',', '.')) ?? 0;
        case SplitMode.percent:
          final text = _ctrlFor(id).text.trim().replaceAll(',', '.');
          out[id] = ((double.tryParse(text) ?? 0) * 100).round();
        case SplitMode.exact:
        case SplitMode.adjustment:
          out[id] = ctx.format.parse(_ctrlFor(id).text) ?? 0;
        case SplitMode.settlement:
          out[id] = 0;
      }
    }
    return out;
  }

  Map<String, int> get _paidBy {
    if (!_multiPayer) return {_payer: _amount};
    final out = <String, int>{};
    for (final entry in _payerCtrls.entries) {
      final value = ctx.format.parse(entry.value.text) ?? 0;
      if (value > 0) out[entry.key] = value;
    }
    return out;
  }

  TextEditingController _ctrlFor(String id) =>
      _shareCtrls.putIfAbsent(id, () => TextEditingController());

  /// Whether to show the reason the form cannot be saved yet.
  ///
  /// Naming a field the user has not reached is nagging, not helping: typing a
  /// description used to be enough to be told off for the empty amount, before
  /// there was any chance to fill it in. So the line stays quiet until either
  /// they have actually been in both fields, or they have asked to save and
  /// deserve an answer.
  bool get _showProblem {
    if (_submitted) return true;
    if (_descriptionCtrl.text.trim().isEmpty) return false;
    return _amountEdited;
  }

  /// Null when the form can be saved; otherwise the reason it cannot.
  String? get _problem {
    if (_descriptionCtrl.text.trim().isEmpty) return l10n.moneyErrorNoName;
    if (_amount <= 0) return l10n.moneyErrorNoAmount;
    if (_selected.isEmpty) return l10n.splitErrorNobody;

    var paid = 0;
    for (final v in _paidBy.values) {
      paid += v;
    }
    if (paid != _amount) {
      // Naming the gap alone ("2,40 unaccounted for") makes the user do the
      // arithmetic to find out what they actually typed. Show the running
      // total against the expense total and the fix is obvious.
      return paid > _amount
          ? l10n.moneyErrorPayersOver(ctx.format.format(paid), ctx.format.format(_amount))
          : l10n.moneyErrorPayersUnder(ctx.format.format(paid), ctx.format.format(_amount));
    }

    final input = _splitInput;
    if (_mode == SplitMode.exact) {
      var assigned = 0;
      for (final v in input.values) {
        assigned += v.round();
      }
      if (assigned != _amount) {
        final off = assigned - _amount;
        return off > 0
            ? l10n.moneyErrorAssignedOver(ctx.format.formatAbs(off))
            : l10n.moneyErrorAssignedUnder(ctx.format.formatAbs(off));
      }
    }
    return validateSplit(mode: _mode, amount: _amount, input: input);
  }

  /// The preview shown under each person, so the effect of any mode is always
  /// visible in real money.
  Map<String, int> get _preview {
    if (_amount <= 0 || _selected.isEmpty) return const {};
    final input = _splitInput;
    if (validateSplit(mode: _mode, amount: _amount, input: input) != null) {
      return const {};
    }
    try {
      return resolveShares(
        mode: _mode,
        amount: _amount,
        input: input,
        seed: widget.entry?.id ?? '',
      );
    } catch (_) {
      return const {};
    }
  }

  // ── autofill ──────────────────────────────────────────────────────────────

  /// Fields the user has typed in. Every other field fills itself with what
  /// the typed ones leave over, split evenly, so the last person never has to
  /// be worked out by hand.
  final Set<String> _typedShares = {};
  final Set<String> _typedPayers = {};

  void _onShareTyped(String id) {
    _typedShares.add(id);
    _fillShares(except: id);
    setState(() {});
  }

  void _onPayerTyped(String id) {
    _typedPayers.add(id);
    _fillPayers(except: id);
    setState(() {});
  }

  void _fillShares({String? except}) {
    if (_mode == SplitMode.exact) {
      _fillRest(_selected, _typedShares, _ctrlFor, _amount, except,
          (text) => ctx.format.parse(text) ?? 0, ctx.format.toInput);
    } else if (_mode == SplitMode.percent) {
      _fillRest(_selected, _typedShares, _ctrlFor, 10000, except,
          (text) => ((double.tryParse(text.trim().replaceAll(',', '.')) ?? 0) * 100).round(),
          (value) => (value / 100).toStringAsFixed(2));
    }
  }

  void _fillPayers({String? except}) {
    if (!_multiPayer) return;
    _fillRest(_people, _typedPayers, (id) => _payerCtrls.putIfAbsent(id, () => TextEditingController()),
        _amount, except, (text) => ctx.format.parse(text) ?? 0, ctx.format.toInput);
  }

  /// Splits what [total] minus the typed fields leaves evenly over the fields
  /// nobody typed in. Nothing is filled when the typed fields already exceed it.
  void _fillRest(
    Iterable<String> ids,
    Set<String> typed,
    TextEditingController Function(String id) ctrlFor,
    int total,
    String? except,
    int Function(String text) parse,
    String Function(int value) format,
  ) {
    final open = [for (final id in ids) if (!typed.contains(id) && id != except) id];
    if (open.isEmpty) return;
    var rest = total;
    for (final id in ids) {
      if (!open.contains(id)) rest -= parse(ctrlFor(id).text);
    }
    final even = rest > 0 ? splitByWeights(rest, {for (final id in open) id: 1}) : const <String, int>{};
    for (final id in open) {
      ctrlFor(id).text = rest < 0 ? '' : format(even[id] ?? 0);
    }
  }

  // ── actions ───────────────────────────────────────────────────────────────

  void _setMode(SplitMode mode) {
    setState(() {
      _mode = mode;
      _typedShares.clear();
      _seedShareControllers();
    });
  }

  /// Pre-fills the per-person fields with an even split, so switching mode
  /// starts from something valid instead of an empty form.
  void _seedShareControllers() {
    if (_selected.isEmpty) return;
    final ids = _selected.toList()..sort();
    switch (_mode) {
      case SplitMode.shares:
        for (final id in ids) {
          _ctrlFor(id).text = '1';
        }
      case SplitMode.percent:
        final even = splitByWeights(10000, {for (final id in ids) id: 1});
        for (final id in ids) {
          _ctrlFor(id).text = (even[id]! / 100).toStringAsFixed(2);
        }
      // Money fields start empty rather than at 0,00. A pre-filled amount is
      // noise you have to clear, and tapping into one lands the caret in the
      // middle of it, which is exactly the case that is awkward to correct.
      // Empty reads as nothing assigned yet, which is the truth.
      case SplitMode.exact:
      case SplitMode.adjustment:
        for (final id in ids) {
          _ctrlFor(id).clear();
        }
      case SplitMode.equal:
      case SplitMode.settlement:
        break;
    }
  }

  void _toggleMultiPayer(bool value) {
    setState(() {
      _multiPayer = value;
      _typedPayers.clear();
      // Deliberately no pre-filled total on the first payer: it would be one
      // more amount to tap into and correct. The counter under the rows says
      // how much is still unaccounted for.
      if (value) _payerCtrls.putIfAbsent(_payer, () => TextEditingController());
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 75,
    );
    if (picked == null) return;
    setState(() => _newImage = File(picked.path));
  }

  Future<void> _showImageSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      // A bottom sheet is laid out against the bottom of the screen, not above
      // the keyboard, so one opened from a focused field lands underneath it.
      // Padding by the keyboard inset lifts it clear instead of racing the
      // keyboard's dismissal, and the padding collapses on its own if the
      // keyboard does go away while the sheet is open.
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.commonTakePhoto),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.commonChooseFromGallery),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) await _pickImage(source);
  }

  Future<void> _save() async {
    if (_problem != null) {
      // No snackbar: the reason appears in the bar directly above the button,
      // which is where the user is already looking.
      setState(() => _submitted = true);
      return;
    }
    setState(() => _saving = true);
    try {
      final entryId = widget.entry?.id ?? ctx.repo.newEntryId();
      var imagePath = _imagePath;
      if (_newImage != null) {
        imagePath = await ctx.repo.uploadReceipt(entryId, _newImage!);
      }
      final input = _splitInput;
      await ctx.repo.saveExpense(
        entryId: entryId,
        isNew: !_isEdit,
        description: _descriptionCtrl.text.trim(),
        amount: _amount,
        currency: ctx.currency,
        date: _date,
        paidBy: _paidBy,
        splitMode: _mode,
        splitInput: input,
        owes: resolveShares(
          mode: _mode,
          amount: _amount,
          input: input,
          seed: entryId,
        ),
        category: _category,
        note: _noteCtrl.text,
        imagePath: imagePath,
        previous: widget.entry,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneySaveFailed('$e'))),
      );
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final problem = _problem;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l10n.moneyEditExpense : l10n.moneyNewExpense)),
      // The action bar is part of the body, not `bottomNavigationBar`.
      // A bottom navigation bar is positioned at the physical bottom of the
      // screen, so on iOS the keyboard covers it. Sitting under an Expanded
      // scroll view inside the body means it rides the shrinking viewport
      // instead, landing directly above the keyboard on every platform
      // (Scaffold.resizeToAvoidBottomInset is on by default).
      body: ReadableWidth(child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _hero(),
                MoneySection(l10n.moneyHeaderPaidBy, children: _payerSection()),
                MoneySection(l10n.moneyHeaderSplit, children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<SplitMode>(
                // Icons rather than labels: five mode names do not fit across
                // a phone, and the line underneath always spells out the
                // selected one anyway.
                segments: [
                  for (final mode in SplitMode.selectable)
                    ButtonSegment<SplitMode>(
                      value: mode,
                      icon: Icon(_modeIcon(mode)),
                      tooltip: mode.label,
                    ),
                ],
                selected: {_mode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) => _setMode(selection.first),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Text(
                '${_mode.label}: ${_mode.hint}',
                style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.outline),
              ),
            ),
            for (final id in _people) _splitRow(id, preview),
          ]),
                MoneySection(l10n.moneyHeaderDetails, children: [
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.moneyFieldNote,
              ),
            ),
            const SizedBox(height: 12),
            _imageSection(),
          ]),
              ],
            ),
          ),
          _actionBar(problem),
        ],
      )),
    );
  }

  /// The two things that actually identify an expense, given the room they
  /// deserve. Everything further down the screen is a qualifier on these two,
  /// so nothing else on the page competes with them for weight.
  Widget _hero() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    InputDecoration bare(String hint, TextStyle? hintStyle) => InputDecoration(
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          hintText: hint,
          hintStyle: hintStyle,
        );

    final titleStyle = moneyHeroTitleStyle(context);
    final amountStyle = moneyHeroAmountStyle(context);

    return MoneyHero(
      children: [
        TextField(
          controller: _descriptionCtrl,
          focusNode: _descriptionFocus,
          // Straight into typing on a new expense; editing an existing one
          // opens without the keyboard covering half the form.
          autofocus: !_isEdit,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _amountFocus.requestFocus(),
          style: titleStyle,
          decoration: bare(
            l10n.moneyWhatWasIt,
            titleStyle?.copyWith(color: scheme.outlineVariant),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        MoneyAmountField(
          controller: _amountCtrl,
          format: ctx.format,
          focusNode: _amountFocus,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.done,
          style: amountStyle,
          onChanged: (_) {
            if (!_amountEdited) setState(() => _amountEdited = true);
          },
          decoration: bare(
            ctx.format.toInput(0),
            amountStyle?.copyWith(color: scheme.outlineVariant),
          ).copyWith(
            prefixText: '${ctx.format.symbol} ',
            prefixStyle: theme.textTheme.titleLarge
                ?.copyWith(color: scheme.outline, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(height: 20),
        // Date and category are attributes of the expense, not questions of
        // their own, so they sit here as quiet chips instead of taking up a
        // row of full-width buttons.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [_dateChip(), _categoryChip()],
        ),
      ],
    );
  }

  Widget _actionBar(String? problem) {
    final scheme = Theme.of(context).colorScheme;
    final blocked = problem != null;
    return MoneyActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (blocked && _showProblem)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                problem,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: scheme.error),
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? l10n.commonSaveChanges : l10n.moneyAddExpense),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateChip() => ActionChip(
        avatar: const Icon(Icons.event_outlined, size: 18),
        label: Text(moneyDateLabel(_date)),
        onPressed: _pickDate,
      );

  Widget _categoryChip() {
    final category = moneyCategory(_category);
    return ActionChip(
      avatar: Icon(category?.icon ?? Icons.category_outlined, size: 18),
      label: Text(category?.label ?? l10n.moneyFieldCategory),
      onPressed: _pickCategory,
    );
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.block_outlined),
              title: Text(l10n.moneyNoCategory),
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final c in kMoneyCategories)
              ListTile(
                leading: Icon(c.icon),
                title: Text(c.label),
                onTap: () => Navigator.of(context).pop(c.key),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _category = picked.isEmpty ? null : picked;
      _categoryTouched = true;
    });
  }

  List<Widget> _payerSection() {
    var paid = 0;
    for (final v in _paidBy.values) {
      paid += v;
    }

    return [
      if (!_multiPayer)
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final id in _people)
              ChoiceChip(
                label: Text(ctx.nameFor(id)),
                selected: _payer == id,
                onSelected: (_) => setState(() => _payer = id),
                // Only the invisible part is trimmed: a chip pads itself out
                // to a 48dp tap target, which does not show but doubles the
                // gap between wrapped rows. The chip keeps its normal size;
                // dropping this is what makes runSpacing mean what it says.
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
          ],
        )
      else ...[
        for (final id in _people)
          Padding(
            // Just enough that adjacent filled fields do not read as one
            // control. Any more and the list starts to sprawl.
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(child: Text(ctx.nameFor(id))),
                const SizedBox(width: 12),
                SizedBox(
                  width: 124,
                  child: MoneyAmountField(
                    controller: _payerCtrls.putIfAbsent(
                        id, () => TextEditingController()),
                    format: ctx.format,
                    textAlign: TextAlign.end,
                    decoration: InputDecoration(
                      isDense: true,
                      prefixText: '${ctx.format.symbol} ',
                      hintText: ctx.format.toInput(0),
                    ),
                    onChanged: (_) => _onPayerTyped(id),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            paid == _amount
                ? l10n.moneyPayersAddUp
                : l10n.moneyAmountOfTotal(ctx.format.format(paid), ctx.format.format(_amount)),
            style: TextStyle(
              fontSize: 12.5,
              color: paid == _amount
                  ? Theme.of(context).colorScheme.outline
                  : Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        dense: true,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        title: Text(l10n.moneySeveralPaid, style: const TextStyle(fontSize: 14)),
        value: _multiPayer,
        onChanged: _toggleMultiPayer,
      ),
    ];
  }

  Widget _splitRow(String id, Map<String, int> preview) {
    final selected = _selected.contains(id);
    final share = preview[id];

    Widget? trailing;
    if (selected && _mode != SplitMode.equal) {
      // Only exact amounts and adjustments are money. A share is a bare
      // multiplier and a percentage is a percentage, so neither carries the
      // currency symbol.
      final isMoney =
          _mode == SplitMode.exact || _mode == SplitMode.adjustment;
      final decoration = InputDecoration(
        isDense: true,
        prefixText: isMoney ? '${ctx.format.symbol} ' : null,
        suffixText: _mode == SplitMode.percent
            ? '%'
            : (_mode == SplitMode.shares ? '\u00D7' : null),
        hintText: isMoney ? ctx.format.toInput(0) : '0',
      );
      trailing = SizedBox(
        width: 124,
        // Exact amounts are money and fill from the right like the total does.
        // Shares are plain integers and percentages want a typed decimal
        // point, so those stay ordinary fields.
        child: _mode == SplitMode.exact
            ? MoneyAmountField(
                controller: _ctrlFor(id),
                format: ctx.format,
                textAlign: TextAlign.end,
                decoration: decoration,
                onChanged: (_) => _onShareTyped(id),
              )
            : TextField(
                controller: _ctrlFor(id),
                textAlign: TextAlign.end,
                keyboardType: TextInputType.numberWithOptions(
                  // Shares reach here too, and 1.5 of them is a fair thing to
                  // want.
                  decimal: true,
                  signed: _mode == SplitMode.adjustment,
                ),
                inputFormatters: [
                  if (_mode == SplitMode.adjustment)
                    // Signed, so the minus has to survive the filter; the
                    // separator rule is applied after it.
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]')),
                  SingleSeparatorFormatter(
                    separator: ctx.format.decimalSeparator,
                    // A share is a multiplier carried in thousandths, a
                    // percentage in hundredths; neither is money, so neither
                    // takes the currency's precision.
                    decimals: _mode == SplitMode.shares ? 3 : 2,
                  ),
                ],
                decoration: decoration,
                onChanged: (_) => _onShareTyped(id),
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      controlAffinity: ListTileControlAffinity.leading,
      value: selected,
      onChanged: (value) {
        setState(() {
          if (value == true) {
            _selected.add(id);
            // A weight of 1 is a meaningful default; an amount of zero is not.
            if (_mode == SplitMode.shares && _ctrlFor(id).text.isEmpty) {
              _ctrlFor(id).text = '1';
            }
          } else {
            _selected.remove(id);
            _typedShares.remove(id);
          }
          if (_typedShares.isNotEmpty) _fillShares();
        });
      },
      title: Text(ctx.nameFor(id)),
      subtitle: share == null
          ? null
          : Text(l10n.moneyPaysShare(ctx.format.format(share)),
              style: const TextStyle(fontSize: 12.5)),
      secondary: trailing,
      ),
    );
  }

  Widget _imageSection() {
    final newImage = _newImage;
    final existing = _imagePath;

    if (newImage == null && existing == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _showImageSourceSheet,
          icon: const Icon(Icons.add_a_photo_outlined, size: 20),
          label: Text(l10n.moneyAttachPhoto),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 180,
            width: double.infinity,
            child: newImage != null
                ? Image.file(newImage, fit: BoxFit.cover)
                : StorageImage(storagePath: existing!, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            TextButton.icon(
              onPressed: _showImageSourceSheet,
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: Text(l10n.commonReplace),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _newImage = null;
                _imagePath = null;
              }),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(l10n.commonRemove),
            ),
          ],
        ),
      ],
    );
  }
}

/// Icon for each split mode in the segmented button.
IconData _modeIcon(SplitMode mode) {
  switch (mode) {
    case SplitMode.equal:
      return Icons.balance;
    case SplitMode.shares:
      return Icons.pie_chart_outline;
    case SplitMode.percent:
      return Icons.percent;
    case SplitMode.exact:
      return Icons.tag;
    case SplitMode.adjustment:
      return Icons.exposure;
    case SplitMode.settlement:
      return Icons.handshake_outlined;
  }
}
