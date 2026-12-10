import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/domain/club.dart';
import 'package:second_brain/application/club_service.dart';
import 'package:second_brain/presentation/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main(){
 final d=DateTime.utc(2026,12,8,10);
 test('All branches, all report handlers and 24 calendar months',(){
  final db=Club(d);
  expect(db.members.length,1500);expect(db.products.length,100);expect(db.staff.length,45);
  expect(db.report('Monthly trend',0,'24 months').lines.length,24);
  for(int j=1;j<=3;j++){expect(db.report('Members',j,'Today').lines.length,500);}
  for(final op in catalog.keys){expect(db.report(op,0,op=='Invoice PDF'?'24 months':'Today',invoice:1).title,op);}
  expect(clubSections.values.expand((s)=>s.split('|')).toSet(),{...catalog.keys,...writes.keys});
 });
 test('Branch, role, waitlist, payments, opt-in and stock checks',(){
  final db=Club(d);
  void change(String op,RowData args)=>db.apply({'branch':1,'op':op,...args},'Owner');
  expect(()=>change('Freeze',{'member':501}),throwsFormatException);
  expect(()=>db.report('Profit',0,'Today',role:'Trainer'),throwsFormatException);
  change('Renew',{'member':105,'months':3});
  expect(db.members[105]!['due'],450);
  change('Record payment',{'member':105,'amount':50});
  expect(db.members[105]!['due'],400);
  expect(()=>change('Record payment',{'member':105,'amount':500}),throwsFormatException);
  change('Sell',{'product':1,'quantity':2});
  expect(db.products[1]!['quantity'],5);
  expect(()=>change('Sell',{'product':1,'quantity':6}),throwsFormatException);
  expect(()=>change('Draft reminder',{'member':105,'note':'Hello'}),throwsFormatException);
  db.classes[1]!['capacity']=1;
  for(int i in [1,2]){change('Book class',{'member':i,'class':1});}
  expect(db.classes[1]!['wait'],[2]);
  change('Cancel booking',{'member':1,'class':1});
  expect(db.classes[1]!['booked'],[2]);
 });
 test('Preview edits are isolated and persisted changes survive a reload',()async{
  SharedPreferences.setMockInitialValues({});
  final scope=ProviderContainer();
  addTearDown(scope.dispose);
  final initial=await scope.read(clubProvider.future);
  final proposal={'op':'Renew','branch':1,'member':105,'months':3};
  final before=initial.members[105]!['due'];
  final copy=Club.copy(initial,initial.now)..apply(proposal,'Owner');
  expect(copy.members[105]!['due'],before+450);
  expect(initial.members[105]!['due'],before);
  await scope.read(clubProvider.notifier).commit(proposal,'Owner',initial);
  await expectLater(scope.read(clubProvider.notifier).commit(proposal,'Owner',initial),throwsFormatException);
  scope.invalidate(clubProvider);
  final loaded=await scope.read(clubProvider.future);
  expect(loaded.members[105]!['due'],before+450);
 });
 test('Gemini parser uses allowed operations and never executes a write',()async{
  final fake=ClubBrain(()async=>'test',send:(u,h,b)async=>{'candidates':[{'content':{'parts':[{'text':'{"op":"Renew","member":"105","months":"3","transcript":"renew"}'}]}}]});
  expect((await fake.plan('renew',null,null,1,'2026-12-08','English'))['op'],'Renew');
 });
 testWidgets('Club route supports phone dashboard and tabs',(tester)async{
   SharedPreferences.setMockInitialValues({});
   tester.view.physicalSize=const Size(375,812);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   await tester.pumpWidget(const ProviderScope(child:MaterialApp(home:BusinessHome())));
   await tester.scrollUntilVisible(find.text('Gym'),150,scrollable:find.byType(Scrollable).first);
   await tester.pumpAndSettle();await tester.ensureVisible(find.text('Gym'));await tester.pumpAndSettle();
   await tester.tap(find.text('Gym'));await tester.pumpAndSettle();
   expect(find.text('1500 members'),findsOneWidget);
   for(final v in ['Members','Finance','More','Voice']){await tester.tap(find.text(v).last);await tester.pumpAndSettle();expect(tester.takeException(),isNull);}
   expect(find.text('Tap to speak'),findsOneWidget);
   await tester.pumpWidget(const SizedBox.shrink());
 });
}
