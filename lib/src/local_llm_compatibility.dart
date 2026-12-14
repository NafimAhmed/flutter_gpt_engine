import 'dart:ffi';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Result of a non-invasive preflight check for local GGUF inference.
///
/// The host app can remain usable on unsupported devices. This does not
/// guarantee native binary availability, model fit in RAM, or GPU offload.
class LocalLlmCompatibility {
  const LocalLlmCompatibility._({
    required this.isSupported,
    required this.message,
  });

  final bool isSupported;
  final String message;

  /// Pure evaluation, useful for diagnostics and unit tests.
  static LocalLlmCompatibility evaluate({
    required bool isAndroid,
    required int sdkInt,
    required bool isArm64Process,
  }) {
    if (!isAndroid) {
      return const LocalLlmCompatibility._(
        isSupported: false,
        message: 'Local GGUF inference currently requires Android.',
      );
    }
    if (sdkInt < 26) {
      return const LocalLlmCompatibility._(
        isSupported: false,
        message: 'Local GGUF inference requires Android 8 (API 26) or later.',
      );
    }
    if (!isArm64Process) {
      return const LocalLlmCompatibility._(
        isSupported: false,
        message: 'Local GGUF inference requires a 64-bit ARM Android process.',
      );
    }
    return const LocalLlmCompatibility._(
      isSupported: true,
      message: 'Android SDK and process ABI meet the basic requirements.',
    );
  }

  /// Checks the running process ABI, not just whether the CPU supports ARM64.
  /// A 64-bit CPU can still be running a 32-bit Android process.
  static Future<LocalLlmCompatibility> check() async {
    if (!Platform.isAndroid) {
      return evaluate(isAndroid: false, sdkInt: 0, isArm64Process: false);
    }
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      return evaluate(
        isAndroid: true,
        sdkInt: info.version.sdkInt,
        isArm64Process: Abi.current() == Abi.androidArm64,
      );
    } catch (_) {
      return const LocalLlmCompatibility._(
        isSupported: false,
        message: 'Unable to verify local AI device compatibility.',
      );
    }
  }
}
