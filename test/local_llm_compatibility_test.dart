import 'dart:io';

import 'package:flutter_gpt_engine/flutter_gpt_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects non-Android platforms', () {
    final result = LocalLlmCompatibility.evaluate(
      isAndroid: false,
      sdkInt: 35,
      isArm64Process: true,
    );
    expect(result.isSupported, isFalse);
  });

  test('rejects Android below API 26', () {
    final result = LocalLlmCompatibility.evaluate(
      isAndroid: true,
      sdkInt: 25,
      isArm64Process: true,
    );
    expect(result.isSupported, isFalse);
  });

  test('rejects a 32-bit or non-ARM64 Android process', () {
    final result = LocalLlmCompatibility.evaluate(
      isAndroid: true,
      sdkInt: 35,
      isArm64Process: false,
    );
    expect(result.isSupported, isFalse);
    expect(result.message, contains('64-bit ARM'));
  });

  test('accepts API 26 and Android 15 ARM64 at preflight', () {
    for (final sdk in [26, 35]) {
      final result = LocalLlmCompatibility.evaluate(
        isAndroid: true,
        sdkInt: sdk,
        isArm64Process: true,
      );
      expect(result.isSupported, isTrue);
    }
  });

  test('unsupported platform rejects load before touching model file', () async {
    if (Platform.isAndroid) return;
    final client = LocalLlmClient();
    addTearDown(client.dispose);
    expect((await client.checkCompatibility()).isSupported, isFalse);
    await expectLater(
      client.loadModel('missing.gguf'),
      throwsA(isA<UnsupportedError>()),
    );
    expect(client.isLoading, isFalse);
    expect(client.isLoaded, isFalse);
  });

  test('unused client can stop and unload without loading native model', () async {
    final client = LocalLlmClient();
    addTearDown(client.dispose);
    await client.stop();
    await client.unloadModel();
    expect(client.isLoaded, isFalse);
  });
}
