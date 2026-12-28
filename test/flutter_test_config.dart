import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

/// Flutter runs this before each test file.
///
/// It loads the fonts of a phone. Without them flutter_test draws every letter
/// as a wide box, and texts that fit in reality would not fit in the tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final fonts = _materialFonts();
  await _load('Roboto', fonts, RegExp(r'^roboto-[a-z]+\.ttf$'));
  await _load('MaterialIcons', fonts, RegExp(r'^materialicons-regular\.otf$'));
  await _load('Noto Color Emoji', [
    File('test/fonts/NotoColorEmoji-subset.ttf'),
  ]);
  await testMain();
}

/// The fonts are part of the Flutter kit, next to the program that runs tests:
/// <flutter>/bin/cache/artifacts/engine/<platform>/flutter_tester
List<File> _materialFonts() {
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  return Directory('${artifacts.path}/material_fonts')
      .listSync()
      .whereType<File>()
      .toList();
}

Future<void> _load(String family, List<File> files, [RegExp? name]) async {
  final font = FontLoader(family);
  for (final file in files) {
    if (name == null ||
        name.hasMatch(file.uri.pathSegments.last.toLowerCase())) {
      font.addFont(
          file.readAsBytes().then((bytes) => bytes.buffer.asByteData()));
    }
  }
  await font.load();
}
