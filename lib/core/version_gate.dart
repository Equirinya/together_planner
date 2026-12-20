import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// Fallback store links, used when `config/app` doesn't override them.
const String _kIosAppId = '6758244336';
const String _kAndroidPackage = 'de.equirinya.couple_planner';

/// Compares two dot-separated version strings numerically.
///
/// Returns a negative number when [a] is older than [b], 0 when they are
/// equivalent, positive when [a] is newer. A trailing build number ("1.2.7+42")
/// is ignored, missing components count as 0 ("1.2" == "1.2.0"), and
/// non-numeric junk is treated as 0 rather than throwing — a malformed value in
/// Firestore must never be able to hard-lock the app.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .split('+')
      .first
      .trim()
      .split('.')
      .map((p) => int.tryParse(RegExp(r'\d+').firstMatch(p)?.group(0) ?? '') ?? 0)
      .toList();

  final pa = parts(a);
  final pb = parts(b);
  for (var i = 0; i < (pa.length > pb.length ? pa.length : pb.length); i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x < y ? -1 : 1;
  }
  return 0;
}

/// `config/app.shuffleSettlement`: whether the settle-up plan breaks ties in a
/// shuffled order instead of by id (see `minimalSettlement`). Kept off until
/// `minRequiredVersion` has pushed everyone past the apps that only know the id
/// order, so all phones in a group suggest the same payments.
final ValueNotifier<bool> shuffleSettlement = ValueNotifier(false);

/// Blocks the app behind a mandatory-update screen when the installed version is
/// older than `config/app.minRequiredVersion`.
///
/// Best-effort by design: while the version is unknown, the document is missing,
/// the field is absent, or the read fails, [child] is shown untouched. Only a
/// successfully read value that is strictly newer than the installed version
/// gates the app. The listener stays live, so raising the minimum while someone
/// has the app open locks it on the spot; lowering it releases them again.
class VersionGate extends StatefulWidget {
  const VersionGate({super.key, required this.child});

  final Widget child;

  @override
  State<VersionGate> createState() => _VersionGateState();
}

class _VersionGateState extends State<VersionGate> {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _configSub;

  String? _installedVersion;
  String? _minRequiredVersion;
  String? _storeUrlOverride;

  @override
  void initState() {
    super.initState();
    _loadInstalledVersion();
    _watchConfig();
  }

  Future<void> _loadInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _installedVersion = info.version);
    } catch (error) {
      if (kDebugMode) print('Version gate: failed to read package info: $error');
    }
  }

  void _watchConfig() {
    _configSub = firestore
        .collection('config')
        .doc('app')
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      final data = snapshot.data() ?? const <String, dynamic>{};
      final min = data['minRequiredVersion'];
      shuffleSettlement.value = data['shuffleSettlement'] == true;
      final url = Platform.isIOS ? data['iosStoreUrl'] : data['androidStoreUrl'];
      setState(() {
        _minRequiredVersion = min is String && min.trim().isNotEmpty ? min : null;
        _storeUrlOverride = url is String && url.trim().isNotEmpty ? url : null;
      });
    }, onError: (Object error) {
      // Unreadable config must not lock anyone out.
      if (kDebugMode) print('Version gate: config read failed: $error');
    });
  }

  @override
  void dispose() {
    _configSub?.cancel();
    super.dispose();
  }

  /// True only when both versions are known and the installed one is older.
  bool get _updateRequired {
    final installed = _installedVersion;
    final min = _minRequiredVersion;
    if (installed == null || min == null) return false;
    return compareVersions(installed, min) < 0;
  }

  @override
  Widget build(BuildContext context) {
    if (!_updateRequired) return widget.child;
    return UpdateRequiredPage(storeUrl: _storeUrlOverride);
  }
}

/// Full-screen, non-dismissible "please update" screen with a button into the
/// platform's app store.
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key, this.storeUrl});

  /// Server-provided store link; falls back to the platform default below.
  final String? storeUrl;

  String get _resolvedStoreUrl {
    final override = storeUrl;
    if (override != null && override.isNotEmpty) return override;
    if (Platform.isIOS) return 'https://apps.apple.com/app/id$_kIosAppId';
    return 'https://play.google.com/store/apps/details?id=$_kAndroidPackage';
  }

  Future<void> _openStore(BuildContext context) async {
    final uri = Uri.parse(_resolvedStoreUrl);
    bool opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(l10n.updateStoreFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final storeName = ios ? 'App Store' : 'Play Store';
    // The website's colours: a green glow from the top and an orange one from
    // the top right.
    const green = Color(0xFF4CD85A);
    const orange = Color(0xFFFFA144);

    // The logo file has a lot of empty space around the knot, so it is drawn
    // larger than its box. A blurred green copy underneath is the website's
    // drop shadow.
    // Phones in landscape get a smaller logo so the button stays on screen.
    final short = MediaQuery.sizeOf(context).height < 500;
    final logoSize = short ? 150.0 : 210.0;
    final logo = SizedBox.square(
      dimension: short ? 86 : 120,
      child: OverflowBox(
        maxWidth: logoSize,
        maxHeight: logoSize,
        child: Stack(
          children: [
            Transform.translate(
              offset: Offset(0, short ? 7 : 10),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
                child: Image.asset(
                  'assets/icon/icon_transparent.png',
                  width: logoSize,
                  height: logoSize,
                  color: green.withValues(alpha: 0.4),
                  colorBlendMode: BlendMode.srcIn,
                ),
              ),
            ),
            Image.asset('assets/icon/icon_transparent.png', width: logoSize, height: logoSize),
          ],
        ),
      ),
    );

    // Back must not escape the gate — on Android it would otherwise pop straight
    // out of the screen and reveal the app underneath.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -1.15),
              radius: 1.1,
              colors: [green.withValues(alpha: 0.2), green.withValues(alpha: 0)],
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1, -1),
                radius: 0.9,
                colors: [orange.withValues(alpha: 0.18), orange.withValues(alpha: 0)],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        logo,
                        SizedBox(height: short ? 12 : 20),
                        Text(
                          'Together Planner',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: short ? 16 : 28),
                        Text(
                          l10n.updateRequired,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.updateRequiredBody,
                          style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: short ? 24 : 36),
                        // Like the store buttons on the website: light, a thin
                        // border, a soft shadow and the store's own logo.
                        FilledButton.icon(
                          onPressed: () => _openStore(context),
                          icon: ios
                              ? const Icon(Icons.apple, size: 26)
                              : const SizedBox.square(dimension: 24, child: CustomPaint(painter: _PlayLogoPainter())),
                          label: Text(l10n.updateOpenStore(storeName)),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 60),
                            backgroundColor: theme.brightness == Brightness.dark
                                ? scheme.surfaceContainerHigh
                                : scheme.surfaceContainerLowest,
                            foregroundColor: scheme.onSurface,
                            elevation: 2,
                            shadowColor: const Color(0x401F2330),
                            side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            textStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Google Play triangle as drawn on the website (its four paths, 512 wide).
class _PlayLogoPainter extends CustomPainter {
  const _PlayLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512, size.height / 512);
    final left = Path()
      ..moveTo(48, 59.5)
      ..cubicTo(42, 65.3, 38.5, 74.3, 38.5, 86)
      ..lineTo(38.5, 426)
      ..cubicTo(38.5, 437.7, 42, 446.7, 48, 452.5)
      ..lineTo(49.9, 454.3)
      ..lineTo(240.4, 263.8)
      ..lineTo(240.4, 259.3)
      ..lineTo(49.9, 57.7)
      ..close();
    final right = Path()
      ..moveTo(303.8, 327.9)
      ..lineTo(240.4, 264.3)
      ..lineTo(240.4, 259.8)
      ..lineTo(303.9, 196.2)
      ..lineTo(305.3, 197)
      ..lineTo(380.5, 239.7)
      ..cubicTo(402, 251.9, 402, 271.9, 380.5, 284.2)
      ..lineTo(305.3, 326.9)
      ..close();
    final bottom = Path()
      ..moveTo(305.2, 327.1)
      ..lineTo(240.4, 262)
      ..lineTo(48, 454.3)
      ..cubicTo(55.1, 461.8, 66.8, 462.7, 80, 455.3)
      ..close();
    final top = Path()
      ..moveTo(305.2, 196.9)
      ..lineTo(80, 69.6)
      ..cubicTo(66.8, 62.1, 55.1, 63.1, 48, 70.6)
      ..lineTo(240.4, 262.9)
      ..close();
    canvas.drawPath(left, Paint()..color = const Color(0xFF4CD85A));
    canvas.drawPath(right, Paint()..color = const Color(0xFFFFA144));
    canvas.drawPath(bottom, Paint()..color = const Color(0xFF34A853));
    canvas.drawPath(top, Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(_PlayLogoPainter oldDelegate) => false;
}
