// lib/shared/services/background_service.dart

import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class BackgroundService {
  BackgroundService._();

  static final FlutterBackgroundService _service = FlutterBackgroundService();

  // NOTE: Do NOT hold a FlutterLocalNotificationsPlugin instance here at class
  // level — the _onStart callback runs in a separate Dart isolate and cannot
  // share state with the main isolate. Each isolate must create its own plugin
  // instance.

  static const String _notificationChannelId = 'walkmate_tracking';
  static const String _notificationChannelName = 'WalkMate Tracking';
  static const int _notificationId = 888;

  // ─── Called once from main isolate (e.g. in main.dart before runApp) ────────

  static Future<void> initializeService() async {
    // Create the notification channel in the main isolate so Android knows
    // about it before the service ever starts. MIUI requires this.
    await _createTrackingChannel();

    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: 'WalkMate Active',
        initialNotificationContent: 'Tracking your walk...',
        foregroundServiceNotificationId: _notificationId,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: _onIosBackground,
      ),
    );
  }

  /// Creates the Android notification channel.
  /// Safe to call multiple times — Android ignores duplicate creates.
  static Future<void> _createTrackingChannel() async {
    final plugin = FlutterLocalNotificationsPlugin();

    // Minimal init just to get access to the Android-specific API.
    const androidSettings =
    AndroidInitializationSettings('ic_notification'); // monochrome icon
    await plugin.initialize(
      const InitializationSettings(android: androidSettings),
    );

    final androidPlugin = plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _notificationChannelId,
        _notificationChannelName,
        description: 'Shows WalkMate tracking progress',
        importance: Importance.low, // silent — no sound/vibration for tracking
        playSound: false,
        enableVibration: false,
        enableLights: false,
        showBadge: false,
      ),
    );
  }

  // ─── Runs in a SEPARATE DART ISOLATE — do not use main-isolate singletons ──

  @pragma('vm:entry-point')
  static void _onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    // Create a fresh plugin instance inside this isolate.
    final notifications = FlutterLocalNotificationsPlugin();

    // Re-create the channel here too — isolate has its own plugin state.
    const androidSettings =
    AndroidInitializationSettings('ic_notification');
    await notifications.initialize(
      const InitializationSettings(android: androidSettings),
    );

    final androidPlugin = notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _notificationChannelId,
        _notificationChannelName,
        description: 'Shows WalkMate tracking progress',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        enableLights: false,
        showBadge: false,
      ),
    );

    // Promote to foreground immediately so MIUI doesn't kill us.
    if (service is AndroidServiceInstance) {
      await service.setAsForegroundService();

      service.on('setAsForeground').listen((_) async {
        await service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((_) async {
        await service.setAsBackgroundService();
      });
    }

    service.on('tracking_update').listen((data) async {
      if (data == null) return;

      final distKm = (data['distanceKm'] as num?)?.toDouble() ?? 0.0;
      final duration = data['duration'] as String? ?? '00:00';
      final kcal = (data['kcal'] as num?)?.toDouble() ?? 0.0;

      await notifications.show(
        _notificationId,
        'WalkMate Active',
        '${distKm.toStringAsFixed(2)} km · $duration · ${kcal.toStringAsFixed(0)} kcal',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _notificationChannelId,
            _notificationChannelName,
            channelDescription: 'Shows WalkMate tracking progress',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            playSound: false,
            enableVibration: false,
            // Use monochrome drawable — NOT @mipmap/ic_launcher
            // MIUI & Android 12+ reject launcher icons as notification icons
            icon: 'ic_notification',
            color: null,
            showWhen: false,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: false,
            presentBadge: false,
            presentSound: false,
          ),
        ),
      );
    });

    service.on('stop_service').listen((_) async {
      await notifications.cancel(_notificationId);
      service.stopSelf();
    });
  }

  @pragma('vm:entry-point')
  static Future<bool> _onIosBackground(ServiceInstance service) async {
    return true;
  }

  // ─── Public API (called from main isolate) ───────────────────────────────

  static Future<void> startService() async {
    final isRunning = await _service.isRunning();
    if (!isRunning) {
      await _service.startService();
    }
  }

  static Future<void> stopService() async {
    final isRunning = await _service.isRunning();
    if (isRunning) {
      _service.invoke('stop_service');
    }
    // Also cancel from main isolate as a safety net
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(_notificationId);
  }

  static void updateNotification({
    required double distanceKm,
    required String duration,
    required double kcal,
  }) {
    _service.invoke('tracking_update', {
      'distanceKm': distanceKm,
      'duration': duration,
      'kcal': kcal,
    });
  }

  static Future<bool> isRunning() => _service.isRunning();
}