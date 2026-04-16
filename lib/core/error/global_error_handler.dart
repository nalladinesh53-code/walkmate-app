// lib/core/error/global_error_handler.dart (FIXED)

import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';

class GlobalErrorHandler {
  GlobalErrorHandler._();

  static bool _initialized = false;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      _logError(
        'flutter',
        details.exceptionAsString(),
        details.stack,
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      _logError(
        'platform',
        error.toString(),
        stack,
      );
      return true;
    };

    runZonedGuarded(() {}, (Object error, StackTrace stack) {
      _logError(
        'zone',
        error.toString(),
        stack,
      );
    });
  }

  static Future<void> _logError(
      String type,
      String message,
      StackTrace? stack,
      ) async {
    final timestamp = DateTime.now().toIso8601String();

    if (kDebugMode) {
      debugPrint('═══════════════════════════════════════════');
      debugPrint('[ERROR][$type] $timestamp');
      debugPrint('Message: $message');
      if (stack != null) {
        debugPrint('Stack trace:');
        debugPrint(stack.toString());
      }
      debugPrint('═══════════════════════════════════════════');
    }

    // PRODUCTION ERROR LOGGING:
    // Integrate your preferred crash reporting service here:
    // - Sentry: Sentry.captureException(Exception(message), stackTrace: stack);
    // - Crashlytics: FirebaseCrashlytics.instance.recordError(error, stack);
    // - Custom: Send to your backend API
  }

  static void reportError(Object error, StackTrace? stack, {String? context}) {
    final message = context != null ? '[$context] $error' : error.toString();
    _logError('manual', message, stack);
  }
}