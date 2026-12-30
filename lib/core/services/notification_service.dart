import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_strings.dart';

/// Handles local notifications for Out-session warnings.
/// Notes:
/// - Android 13+ requires POST_NOTIFICATIONS runtime permission (requested on init).
/// - Background execution is limited by OS; we schedule notifications at event time
///   so they fire even if the app is closed (subject to OEM restrictions).
/// - When the app resumes, callers should reconcile state via [reconcileActiveOut].
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _out20Id = 2001;
  static const int _out30Id = 2002;
  static const String _channelId = 'checkpoint_out_warnings';

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
    } catch (_) {
      // timezone init may fail in tests; notifications will be skipped.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    try {
      await _plugin.initialize(settings);
      await _requestAndroidPermission();
      _initialized = true;
    } catch (e) {
      debugPrint('Notification init skipped: $e');
    }
  }

  Future<void> _requestAndroidPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  NotificationDetails get _details {
    final l10n = AppStrings.current;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        l10n.t('notif_channel_name'),
        channelDescription: l10n.t('notif_channel_desc'),
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
    );
  }

  /// Schedule 20-min and 30-min warnings based on when the user went Out.
  Future<void> scheduleOutWarnings(DateTime outAt, {bool enable20 = true, bool enable30 = true}) async {
    if (!_initialized) return;
    await cancelOutWarnings();
    final now = DateTime.now();
    final l10n = AppStrings.current;

    Future<void> schedule(int id, int minutes, String title, String body) async {
      final scheduled = outAt.add(Duration(minutes: minutes));
      if (!scheduled.isAfter(now)) return; // already passed
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tz.TZDateTime.from(scheduled, tz.local),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        debugPrint('Failed to schedule notification $id: $e');
      }
    }

    if (enable20) {
      await schedule(
        _out20Id,
        20,
        l10n.t('notif_out20_title'),
        l10n.t('notif_out20_body'),
      );
    }
    if (enable30) {
      await schedule(
        _out30Id,
        30,
        l10n.t('notif_out30_title'),
        l10n.t('notif_out30_body'),
      );
    }
  }

  Future<void> cancelOutWarnings() async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(_out20Id);
      await _plugin.cancel(_out30Id);
    } catch (_) {}
  }

  /// Call when app resumes to ensure notifications match actual state.
  /// If there is no active out session, cancels scheduled warnings.
  Future<void> reconcileActiveOut({required DateTime? activeOutAt, bool enable20 = true, bool enable30 = true}) async {
    if (activeOutAt == null) {
      await cancelOutWarnings();
    } else {
      await scheduleOutWarnings(activeOutAt, enable20: enable20, enable30: enable30);
    }
  }
}
