import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/presentation/app.dart';

void main() {
  testWidgets('Overview opens the selected branch and matching member queue', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: router,
          home: const Scaffold(
            body: SafeArea(child: SingleChildScrollView(child: GymOverview())),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch gym branch'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<GymBranch>,
        GymBranch.values.last.title,
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(gymBranchProvider), GymBranch.values.last);

    final desk = container.read(deskProvider(Sector.gym));
    final now = DateTime.now();
    final beforePayment = desk.gymQueueCounts(now);
    final member = desk.list(now, memberQueue: GymTopic.dues).first;
    desk.apply(
      now,
      'Collect fees',
      id: member['id'] as int,
      amount: member['due'] as int,
    );
    await tester.pumpAndSettle();
    final totals = desk.gymQueueCounts(now);
    expect(totals.dues, beforePayment.dues - 1);
    final duesTile = find.ancestor(
      of: find.text('Owe fees'),
      matching: find.byType(InkWell),
    );
    expect(
      find.descendant(of: duesTile, matching: find.text('${totals.dues}')),
      findsOneWidget,
    );
    await tester.tap(find.text('Owe fees'));
    await tester.pumpAndSettle();
    final fees = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Fees due'),
    );
    expect(fees.selected, isTrue);
    expect(find.text('${totals.dues} records'), findsOneWidget);
    router.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text(GymBranch.values.last.title), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Report search includes rows beyond the first screen', (
    tester,
  ) async {
    final report = GymReport(
      const GymRequest(GymTopic.members, 'Member list'),
      '2026-12-10',
      [for (var n = 1; n <= 40; n++) (label: 'Member $n', value: 'Plan')],
      '40',
      '40 members',
      'Members',
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          navigatorKey: router,
          home: GymDetails(report, false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.ensureVisible(search);
    await tester.enterText(search, 'member 40');
    await tester.pumpAndSettle();
    expect(find.text('Member 40'), findsOneWidget);
    expect(find.text('Matches  ·  1 of 40'), findsOneWidget);
    await tester.enterText(search, 'unknown');
    await tester.pumpAndSettle();
    expect(find.textContaining('No matching details'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear report search'));
    await tester.pumpAndSettle();
    expect(find.text('Details  ·  40'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
