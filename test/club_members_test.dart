import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:second_brain/application/club_service.dart';
import 'package:second_brain/domain/club.dart';
import 'package:second_brain/presentation/gym_app.dart';

void main() {
  testWidgets('Branch, member queue and exact ID combine and reset together', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const MaterialApp(home: ClubPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deira').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Members').last);
    await tester.pumpAndSettle();
    final db = scope.read(clubProvider).requireValue;
    final due = db.members.values.where(
      (m) => db.visible(m, 'Owner', 2) && numOf(m['due']) > 0,
    );
    expect(due, isNotEmpty);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Fees due'));
    await tester.pumpAndSettle();
    expect(find.text('${due.length} members'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '#${due.first['id']}');
    await tester.pumpAndSettle();
    expect(find.text('1 member'), findsOneWidget);
    expect(find.text(db.label(due.first)), findsOneWidget);
    await tester.enterText(find.byType(TextField), '#105');
    await tester.pumpAndSettle();
    expect(find.text('No members match this view.'), findsOneWidget);
    await tester.tap(find.text('Clear search and filters'));
    await tester.pumpAndSettle();
    expect(find.text('500 members'), findsOneWidget);

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    final role = find.byType(DropdownButtonFormField<String>).last;
    await tester.ensureVisible(role);
    await tester.tap(role);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trainer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Members').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Fees due'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Frozen'), findsNothing);
    expect(find.textContaining('AED'), findsNothing);
    final trainerRoster = db.members.values.where(
      (m) => db.visible(m, 'Trainer', 1),
    );
    expect(find.text('${trainerRoster.length} members'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
