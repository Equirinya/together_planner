import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';

// =============================================================================
// Quantity editor (bottom sheet, floats above the number keyboard)
// =============================================================================

/// Lets a number field hold digits with at most one decimal separator,
/// either a comma or a point. A second one ("1.250,5", "1,2,3") is not
/// accepted as typed, so the number is never ambiguous. Read it with
/// [parseDecimal].
final decimalInputFormatter = TextInputFormatter.withFunction(
  (oldValue, newValue) => RegExp(r'^\d*[.,]?\d*$').hasMatch(newValue.text) ? newValue : oldValue,
);

/// A number typed with a comma or a point as the decimal separator; null
/// when there is no number.
num? parseDecimal(String text) => num.tryParse(text.trim().replaceAll(',', '.'));

class QuantityEditor extends StatefulWidget {
  const QuantityEditor({
    super.key,
    required this.initialUnitId,
    required this.initialQty,
    required this.lang,
    required this.onChanged,
  });

  final String initialUnitId;
  final num initialQty;
  final String lang;
  // Called on every change so it survives even if the sheet is dismissed via
  // the keyboard close gesture. Never called when nothing was changed.
  final Future<void> Function(String unitId, num? qty) onChanged;

  @override
  State<QuantityEditor> createState() => _QuantityEditorState();
}

class _QuantityEditorState extends State<QuantityEditor> {
  late final TextEditingController _ctrl;
  late String _unitId;
  bool _changed = false;

  StreamSubscription<bool>? _kbSub;
  bool _keyboardWasVisible = false;

  // Typed with a comma or a point, whichever the keyboard offers.
  num get _qty => parseDecimal(_ctrl.text) ?? 0;

  /// [q] with a decimal comma except in English, like amounts everywhere else.
  String _text(num q) => widget.lang == 'en' ? fmtQty(q) : fmtQty(q).replaceAll('.', ',');

  @override
  void initState() {
    super.initState();
    // Opens on the amount and unit the list shows: 4 kg, not the 4002 g
    // that is stored.
    final (qty, unitId) = UnitsCache.instance.shown(widget.initialQty, widget.initialUnitId);
    _unitId = unitId ?? widget.initialUnitId;
    final text = _text(qty);
    _ctrl = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);

    // Close the sheet when the keyboard is dismissed — only after it opened once.
    _kbSub = KeyboardVisibilityController().onChange.listen((visible) {
      if (visible) {
        _keyboardWasVisible = true;
      } else if (_keyboardWasVisible && mounted) {
        final animation = ModalRoute.of(context)?.animation;
        final closing = animation?.status == AnimationStatus.reverse
            || animation?.status == AnimationStatus.dismissed;
        if (!closing) Navigator.of(context).maybePop();
      }
    });
  }

  @override
  void dispose() {
    _kbSub?.cancel();
    _push();
    _ctrl.dispose();
    super.dispose();
  }

  void _bump(int direction) {
    // The same steps as everywhere else: 950 g + 1 step is 1 kg.
    final (next, unitId) = UnitsCache.instance.step(_qty, _unitId, direction);
    setState(() {
      _ctrl.text = _text(next);
      _unitId = unitId ?? _unitId;
      _changed = true;
    });
    _push();
  }

  void _push() {
    if (_changed) widget.onChanged(_unitId, _qty == 0 ? null : _qty);
  }

  @override
  Widget build(BuildContext context) {
    final units = UnitsCache.instance.forPicker(widget.lang);
    DropdownMenuItem<String> item(UnitModel u) =>
        DropdownMenuItem(value: u.id, child: Text(u.display(widget.lang, _qty)));
    return Padding(
      padding: EdgeInsets.fromLTRB(
          12, 12, 12, MediaQuery.of(context).viewInsets.bottom + 12),
      child: Row(
        children: [
          IconButton.filledTonal(
              icon: const Icon(Icons.remove), onPressed: () => _bump(-1)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              textAlign: TextAlign.center,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [decimalInputFormatter],
              decoration:
              const InputDecoration(border: OutlineInputBorder()),
              onChanged: (_) => setState(() => _changed = true),
              onSubmitted: (_) {
                _push();
                Navigator.of(context).maybePop();
              },
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: UnitsCache.instance.byId(_unitId) != null ? _unitId : null,
            // The everyday units first, the rest alphabetically below a line.
            items: [
              for (final u in units.common) item(u),
              if (units.common.isNotEmpty && units.other.isNotEmpty)
                const DropdownMenuItem(enabled: false, value: '', child: Divider()),
              for (final u in units.other) item(u),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _unitId = v;
                _changed = true;
              });
              _push();
            },
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
              icon: const Icon(Icons.add), onPressed: () => _bump(1)),
        ],
      ),
    );
  }
}
