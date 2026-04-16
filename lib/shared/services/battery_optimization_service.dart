import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

class BatteryOptimizationService {
  /// Check if battery optimization is ignored
  static Future<bool> isIgnoringOptimizations() async {
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }

  /// Request to disable battery optimization
  static Future<void> requestDisable(BuildContext context) async {
    final status = await Permission.ignoreBatteryOptimizations.status;

    if (status.isGranted) return;

    if (status.isDenied) {
      final result = await Permission.ignoreBatteryOptimizations.request();

      if (!result.isGranted) {
        _showManualDialog(context);
      }
    } else if (status.isPermanentlyDenied) {
      _showManualDialog(context);
    }
  }

  /// Show manual instruction dialog
  static void _showManualDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Allow Background Tracking"),
        content: const Text(
          "To track your walk accurately, please allow WalkMate to run in background.\n\n"
              "Go to Settings → Battery → Remove restrictions.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await openAppSettings();
            },
            child: const Text("Open Settings"),
          ),
        ],
      ),
    );
  }
}