import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import '../server/gym.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:second_brain/presentation/gym_app.dart';
import 'package:second_brain/domain/gym_workspace.dart';

void main(){
  testWidgets('A new installation creates an empty named gym and restores it', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(overrides:[unlockLocalOwnerProvider.overrideWithValue(() async=>true)],child:const GymApp()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Owner setup'),170,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Owner setup'));
    await tester.tap(find.text('Owner setup'));await tester.pumpAndSettle();
    expect(find.text('Connect to a shared gym'),findsOneWidget);
    await tester.tap(find.text('Gym on this device'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first,'Atlas Fitness');
    await tester.tap(find.text('Create gym'));
    await tester.pumpAndSettle();
    expect(find.text('ATLAS FITNESS'),findsOneWidget);
    expect(find.text('0 members'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(ProviderScope(overrides:[unlockLocalOwnerProvider.overrideWithValue(() async=>true)],child:const GymApp()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Owner setup'),170,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Owner setup'));
    await tester.tap(find.text('Owner setup'));await tester.pumpAndSettle();
    await tester.tap(find.text('Gym on this device'));await tester.pumpAndSettle();
    expect(find.text('ATLAS FITNESS'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('Real attendance and members survive midnight without synthetic visits',(){
    final brand=GymBrand('atlas','Atlas',['Main'],0xff175c51);
    final events=[
      {'at':'2026-12-08T08:00:00Z','command':{'op':'Add member','branch':1,'name':'Alex','phone':'1234567','plan':'Basic','clock':'08:00'}},
      {'at':'2026-12-08T08:12:00Z','command':{'op':'Check in','branch':1,'member':'1','method':'Desk','clock':'08:12'}},
    ];
    final gym=restoreGym(brand,events,DateTime.utc(2026,12,9));
    expect(gym.members.length,1);
    expect(gym.occupied(1),0);
    expect(gym.report('Attendance',1,'Yesterday').summary,'1 visits');
    expect(gym.report('Attendance',1,'Today').summary,'0 visits');
  });
  test('Gym credentials isolate records and stale device writes fail',(){
    final sqlite=sqlite3.openInMemory();addTearDown(sqlite.dispose);
    final store=GymStore(sqlite);
    final a=store.brandFor(store.provision('North gym',['North'],0xff234567))!;
    final b=store.brandFor(store.provision('South gym',['South'],0xff678901))!;
    expect(store.brandFor('unknown'),isNull);
    final change={'revision':0,'date':store.clock().toIso8601String().substring(0,10),'command':{'op':'Add member','name':'Alex','phone':'1234567','plan':'Basic','branch':1}};
    store.append(a,change);
    expect(store.snapshot(a)['events'],hasLength(1));
    expect(store.snapshot(b)['events'],isEmpty);
    expect(()=>store.append(a,change),throwsA(anything));
    expect(()=>store.append(b,{...change,'command':{...change['command'] as Map,'branch':2}}),throwsFormatException);
  });
}
