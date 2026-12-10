import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import 'member_portal.dart';

final _alarms = FlutterLocalNotificationsPlugin();
int reminderId(MemberPortal m, String slot) =>
    '${m.brand['id']}|${m.data['id']}|$slot'.codeUnits.fold(
      17,
      (v, c) => (v * 31 + c) & 0x7fffffff,
    );
Future<void> scheduleClassReminder(
  MemberPortal m,
  String slot,
  String label,
) async {
  final parts = slot.split('|');
  final at = DateTime.parse('${parts[2]}T${parts[3]}:00+05:30')
      .subtract(const Duration(minutes: 30));
  if (!at.isAfter(DateTime.now())) return;
  zones.initializeTimeZones();
  await _alarms.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ),
  );
  await _alarms
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.requestNotificationsPermission();
  await _alarms.zonedSchedule(
    reminderId(m, slot),
    'Class in 30 minutes',
    label,
    tz.TZDateTime.from(at, tz.UTC),
    const NotificationDetails(
      android: AndroidNotificationDetails('gym_classes', 'Class reminders'),
      iOS: DarwinNotificationDetails(),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

Future<void> cancelClassReminder(MemberPortal m, String slot) =>
    _alarms.cancel(reminderId(m, slot));
