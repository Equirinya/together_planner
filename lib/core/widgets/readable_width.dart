import 'package:flutter/widgets.dart';

/// Keeps a list-like page at a readable width, centred, on tablets and in
/// landscape, instead of stretching every row across the whole screen.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child),
      );
}
