import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:second_brain/presentation/gym_app.dart';

void main() {
  for (final role in ['Member','Staff','Admin','Owner']) {
    testWidgets('Sample picker opens the $role workspace', (tester) async {
      rootBundle.evict('assets/member_catalog.json');
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const ProviderScope(child:GymApp()));
      await tester.pump(const Duration(seconds:1));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Explore sample gym'),160,scrollable:find.byType(Scrollable).first);
      await tester.tap(find.text('Explore sample gym'));await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(role));
      await tester.tap(find.text(role));
      for(var i=0;i<10;i++) {await tester.pump(const Duration(milliseconds:100));}
      final shown=tester.widgetList<Text>(find.byType(Text)).map((t)=>t.data).join(' | ');
      expect(find.byType(LinearProgressIndicator),findsNothing,reason:shown);
      if (role=='Member') {
        expect(find.text('Home'),findsWidgets);
      } else {
        expect(find.text('$role dashboard'),findsOneWidget);
        expect(find.text('Settled revenue'),role=='Owner'?findsOneWidget:findsNothing);
        expect(find.text('Full owner workspace'),role=='Owner'?findsOneWidget:findsNothing);
        expect(find.text('Send announcement'),role=='Staff'?findsNothing:findsOneWidget);
        await tester.ensureVisible(find.text('Use sample pass'));
        await tester.tap(find.text('Use sample pass'));await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
      }
    });
  }
}
