// What the tests that draw whole screens need to run without a device: real
// fonts and a stand-in for the Firebase setup.

import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';

/// Real fonts instead of the test font's black boxes: Roboto and the Material
/// icons from the Flutter SDK, Material Design Icons from its package.
Future<void> loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final sdkFonts = '$flutterRoot/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold', 'Light']) '$sdkFonts/Roboto-$w.ttf',
  ]);
  await load('MaterialIcons', ['$sdkFonts/MaterialIcons-Regular.otf']);
  final pubCache = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['HOME']}/.pub-cache';
  final mdi = Directory('$pubCache/hosted/pub.dev')
      .listSync()
      .firstWhere((d) => d.path.contains('flutter_material_design_icons-'));
  await load('packages/flutter_material_design_icons/Material Design Icons',
      ['${mdi.path}/assets/materialdesignicons-webfont.ttf']);
}

/// The stock core mock, plus a storage bucket: without one Storage throws
/// before an image load even starts, instead of failing like a missing image.
class FakeFirebaseCore implements TestFirebaseCoreHostApi {
  final options = CoreFirebaseOptions(
    apiKey: 'test',
    projectId: 'test',
    appId: 'test',
    messagingSenderId: 'test',
    storageBucket: 'test.appspot.com',
  );

  @override
  Future<CoreInitializeResponse> initializeApp(String appName, CoreFirebaseOptions request) async =>
      CoreInitializeResponse(name: appName, options: options, pluginConstants: {});

  @override
  Future<List<CoreInitializeResponse>> initializeCore() async =>
      [CoreInitializeResponse(name: defaultFirebaseAppName, options: options, pluginConstants: {})];

  @override
  Future<CoreFirebaseOptions> optionsFromResource() async => options;
}
