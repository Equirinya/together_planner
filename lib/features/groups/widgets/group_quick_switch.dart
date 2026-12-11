import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wraps the "More" tab's icon: a tap still opens More, but holding it shows
/// the user's groups. Sliding the finger up and down highlights one, and
/// letting go switches to it. Letting go anywhere off the list switches to
/// nothing.
///
/// Above a bottom bar the list opens upwards with [groups]' first entry
/// nearest the finger; beside a side rail it opens to the right.
class GroupQuickSwitch extends StatefulWidget {
  const GroupQuickSwitch({
    super.key,
    required this.groups,
    required this.selectedGroup,
    required this.onSelect,
    required this.child,
  });

  /// (id, name) of every group, the ones to offer first first.
  final List<(String, String)> groups;
  final String? selectedGroup;
  final void Function(String groupId) onSelect;
  final Widget child;

  @override
  State<GroupQuickSwitch> createState() => _GroupQuickSwitchState();
}

class _GroupQuickSwitchState extends State<GroupQuickSwitch> {
  static const double _rowHeight = 52;
  static const double _padding = 8;
  static const double _width = 240;

  OverlayEntry? _entry;
  // Where the list is drawn, in global coordinates, and which row the finger
  // is on (null: none).
  Rect _listRect = Rect.zero;
  bool _opensUp = true;
  int? _highlighted;

  // The rows top to bottom: above a bottom bar the first group is drawn
  // nearest the finger, so the order is reversed there.
  List<(String, String)> get _rows =>
      _opensUp ? widget.groups.reversed.toList() : widget.groups;

  void _open(LongPressStartDetails details) {
    if (widget.groups.length < 2) return;
    final box = context.findRenderObject() as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQuery.sizeOf(context);
    final height = widget.groups.length * _rowHeight + 2 * _padding;
    // A bottom bar sits at the bottom of the screen; a rail does not.
    _opensUp = anchor.bottom > screen.height - 120;
    if (_opensUp) {
      final right = (anchor.center.dx + _width / 2).clamp(_width + 8, screen.width - 8).toDouble();
      _listRect = Rect.fromLTWH(right - _width, anchor.top - 12 - height, _width, height);
    } else {
      final top = (anchor.center.dy - height / 2).clamp(8.0, screen.height - height - 8).toDouble();
      _listRect = Rect.fromLTWH(anchor.right + 12, top, _width, height);
    }
    _highlighted = null;
    HapticFeedback.mediumImpact();
    _entry = OverlayEntry(builder: _buildList);
    Overlay.of(context).insert(_entry!);
  }

  void _move(Offset globalPosition) {
    if (_entry == null) return;
    // Only the height counts, so the finger can drift sideways freely.
    final row = ((globalPosition.dy - _listRect.top - _padding) / _rowHeight).floor();
    final next = row >= 0 && row < widget.groups.length ? row : null;
    if (next == _highlighted) return;
    _highlighted = next;
    if (next != null) HapticFeedback.selectionClick();
    _entry!.markNeedsBuild();
  }

  void _close({required bool select}) {
    final entry = _entry;
    if (entry == null) return;
    final picked = _highlighted;
    final rows = _rows;
    entry.remove();
    _entry = null;
    _highlighted = null;
    if (select && picked != null) {
      final id = rows[picked].$1;
      if (id != widget.selectedGroup) widget.onSelect(id);
    }
  }

  @override
  void dispose() {
    _entry?.remove();
    super.dispose();
  }

  Widget _buildList(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final rows = _rows;
    return Positioned.fromRect(
      rect: _listRect,
      child: Material(
        elevation: 6,
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(_padding),
          child: Column(
            children: [
              for (final (i, (id, name)) in rows.indexed)
                Container(
                  height: _rowHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: i == _highlighted ? cs.secondaryContainer : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: cs.primaryContainer,
                        foregroundColor: cs.onPrimaryContainer,
                        child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (id == widget.selectedGroup) Icon(Icons.check, size: 20, color: cs.primary),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // As big as the tab's highlight, so holding anywhere on it works.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: _open,
      onLongPressMoveUpdate: (d) => _move(d.globalPosition),
      onLongPressEnd: (_) => _close(select: true),
      onLongPressCancel: () => _close(select: false),
      child: SizedBox(width: 64, height: 32, child: Center(child: widget.child)),
    );
  }
}
