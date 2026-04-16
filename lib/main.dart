// lib/main.dart (FINAL FIXED VERSION)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'app.dart';
import 'core/database/database_helper.dart';
import 'core/error/global_error_handler.dart';
import 'shared/services/notification_service.dart';
import 'shared/services/notification_scheduler.dart';

void main() async {
  // Initialize error handling first
  GlobalErrorHandler.initialize();

  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  await DatabaseHelper.database;

  // Initialize timezone
  tz.initializeTimeZones();
  try {
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    final String timezoneName = timezoneInfo.identifier;
    tz.setLocalLocation(tz.getLocation(timezoneName));
  } catch (e) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  // Initialize notifications
  await NotificationService.initialize();

  // Initialize background service
  await initializeBackgroundService();

  // Schedule notifications based on user preferences
  await NotificationScheduler.runOnAppLaunch();

  // Set system UI
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D0D1A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const ProviderScope(child: WalkMateApp()));
}

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: _onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'walkmate_tracking',
      initialNotificationTitle: 'WalkMate',
      initialNotificationContent: 'Tracking your walk',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: _onStart,
      onBackground: _onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) async {
  if (service is AndroidServiceInstance) {
    service.on('stopService').listen((event) {
      service.stopSelf();
    });
  }

  service.on('update').listen((event) {
    if (event != null && event is Map<String, dynamic>) {
      service.invoke('bg_update', event);
    }
  });
}

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  return true;
}