import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';
import '../util/fmt.dart';

/// Local reminders: one notification 60 minutes before a booking.
///
/// Everything here is best-effort. If the platform refuses notifications the
/// app keeps working and the booking still exists; the reminder toggle in the
/// booking screen is the source of truth for whether we tried.
class ReminderService {
  ReminderService({this.enabled = true});

  final bool enabled;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const String _channelId = 'miad_reminders';

  Future<void> init() async {
    if (!enabled) return;
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      } catch (_) {
        // Falls back to the package default when the zone is unavailable.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings);
      _ready = true;
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('ReminderService init failed: $e');
      _ready = false;
    }
  }

  int _notificationId(String appointmentId) =>
      appointmentId.hashCode & 0x7fffffff;

  Future<bool> schedule(Appointment appointment, Provider provider,
      Service service) async {
    if (!enabled || !_ready || !appointment.reminder) return false;
    final startsAt = appointment.startsAt;
    final when = startsAt.subtract(const Duration(minutes: 60));
    if (when.isBefore(DateTime.now())) return false;
    try {
      await _plugin.zonedSchedule(
        _notificationId(appointment.id),
        'ميعادك في ${provider.name}',
        '${service.name} — ${relativeDate(startsAt, DateTime.now())} ${timeLabel(appointment.startMin)}',
        tz.TZDateTime.from(when, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'تذكير المواعيد',
            channelDescription: 'تنبيه قبل ميعادك بساعة',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (e) {
      debugPrint('ReminderService schedule failed: $e');
      return false;
    }
  }

  Future<void> cancel(String appointmentId) async {
    if (!enabled || !_ready) return;
    try {
      await _plugin.cancel(_notificationId(appointmentId));
    } catch (e) {
      debugPrint('ReminderService cancel failed: $e');
    }
  }
}
