import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/domain/gym.dart';

void main() {
  test('Gym desk edits, times, partial payments and PT report agree', () {
    final gym = DemoGym();
    addTearDown(gym.close);
    final arrival = DateTime(2026, 12, 9, 9, 17);
    final departure = arrival.add(const Duration(minutes: 44));
    gym.apply(arrival, 'Add member', name: 'Demo Member', note: '0005551234', extra: 'Basic');
    gym.apply(arrival, 'Check in', id: 501);
    gym.apply(departure, 'Check out', id: 501);
    final visit = gym.open(arrival).select('SELECT arrived, departed FROM visits WHERE id=501').single;
    expect(visit['arrived'], '09:17');
    expect(visit['departed'], '10:01');
    gym.apply(arrival, 'Collect fees', id: 501, amount: 35);
    expect(gym.list(arrival, search: '#501').single['due'], 115);
    gym.apply(arrival, 'Add expense', name: 'Towels', amount: 25);
    expect(gym.listGymItems(arrival, 'expenses', search: 'Towels').single['amount'], 25);
    for (final kind in ['classes', 'trials', 'leads']) {
      gym.apply(arrival, 'Add event', name: 'Sample event', note: '10:00', extra: kind);
      expect(gym.listGymItems(arrival, kind, search: 'Sample event').single['details'], '10:00');
    }
    final sessions = gym.listGymItems(arrival, 'sessions');
    expect(sessions, isNotEmpty);
    final report = gym.report(const GymRequest(GymTopic.sessions, 'PT sessions', period: 'today'), arrival);
    expect(report.rows.length, sessions.length);
  });
}
