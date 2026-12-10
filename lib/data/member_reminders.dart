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
  await _prepareReminder();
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

Future<void> _prepareReminder() async {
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
}

Future<void> reminderPreference(
  MemberPortal m,
  String preference,
  bool on,
) async {
  if (![
    'workoutReminders',
    'waterReminders',
    'classReminders',
  ].contains(preference))
    return;
  if (preference == 'classReminders') {
    for (final entry in (m.data['bookings'] as Map).entries.where(
      (e) => e.key.toString().startsWith('class|') && e.value == 'Booked',
    )) {
      final slot = entry.key.toString();
      if (on) {
        await scheduleClassReminder(m, slot, slot.split('|')[1]);
      } else {
        await cancelClassReminder(m, slot);
      }
    }
    return;
  }
  await _prepareReminder();
  final id = reminderId(m, preference);
  if (!on) {
    await _alarms.cancel(id);
    return;
  }
  final now = DateTime.now(),
      target = DateTime(
        now.year,
        now.month,
        now.day,
        preference == 'waterReminders' ? 12 : 7,
      );
  final start = target.isAfter(now)
      ? target
      : target.add(const Duration(days: 1));
  await _alarms.zonedSchedule(
    id,
    preference == 'waterReminders' ? 'Water check-in' : 'Your daily workout',
    m.brand['name'],
    tz.TZDateTime.from(start, tz.UTC),
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'member_routines',
        'Member reminders',
      ),
      iOS: DarwinNotificationDetails(),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    matchDateTimeComponents: DateTimeComponents.time,
  );
}
