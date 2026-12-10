import 'dart:convert';
import 'dart:io';

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/data/gym_ai.dart';
import 'package:second_brain/data/desk.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/presentation/app.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 final db=DemoGym();
 final day=DateTime.utc(2026,12,7);
 tearDownAll(db.close);
 GymReport demo(GymTopic topic)=>db.report(GymRequest(topic,topic.title),day);
 test('500 individual profiles, 10 coaches and one year of attendance',(){
   expect(demo(GymTopic.members).rows.length,500);
   expect(demo(GymTopic.trainers).rows.length,10);
   expect(demo(GymTopic.arrivals).rows.length,demo(GymTopic.departures).rows.length+demo(GymTopic.inside).rows.length);
   expect(db.report(const GymRequest(GymTopic.attendance,'year',period:'year',group:'day'),day).rows.length,365);
   expect(demo(GymTopic.growth).bars.length,6);
   expect(demo(GymTopic.profit).amount,demo(GymTopic.payments).amount!-demo(GymTopic.expenses).amount!);
 });
 test('Branch files isolate member edits and retain the active branch on reports',(){
   final dir=Directory.systemTemp.createTempSync();
   final previousDirectory=demoDirectory;
   demoDirectory=dir.path;
   final locations=[for(final branch in GymBranch.values)DemoGym(branch:branch)];
   try{
     for(final location in locations){
       final roster=location.report(const GymRequest(GymTopic.members,'Roster'),day);
       expect(roster.rows.length,500);
       expect(roster.branch,location.branch);
       expect(roster.business,contains(location.branch.title));
     }
     locations[1].apply(day,'Add member',name:'Branch Test',note:'5550000');
     expect(locations.first.list(day,search:'Branch Test'),isEmpty);
     expect(locations.last.list(day,search:'Branch Test'),isEmpty);
     locations[1].close();
     expect(locations[1].list(day,search:'Branch Test').single['id'],501);
     final people=locations.map((location)=>location.list(day,search:'#105').single['phone']);
     expect(people.toSet().length,GymBranch.values.length);
   }finally{
     for(final location in locations){location.close();}
     demoDirectory=previousDirectory;
     dir.deleteSync(recursive:true);
   }
 });
 test('Two-year attendance uses calendar dates without changing one-year business reports',(){
   final request=localGym('Attendance for the last 24 months',null)!;
   expect(request.period,'twoYears');
   final start=dayKey(historyStart(day,months:gymHistoryMonths));
   final report=db.report(GymRequest(request.topic,request.words,period:request.period,group:'day'),day);
   expect(report.rows.first.label,start);
   expect(report.rows.last.label,dayKey(day));
   expect(report.rows.length,day.difference(historyStart(day,months:24)).inDays+1);
   expect(()=>datesFor(WorkQuery(Sector.cleaning,Measure.bookings,'24 months',period:'twoYears'),day),throwsException);
 });
 test('Existing daily snapshot backfills old dates while preserving today’s edits',(){
   final dir=Directory.systemTemp.createTempSync();
   final previousDirectory=demoDirectory;
   demoDirectory=dir.path;
   final legacy=DemoGym();
   try{
     legacy.apply(day,'Add member',name:'Carry Forward',note:'5550001');
     final store=legacy.open(day),cutoff=dayKey(historyStart(day));
     store.execute('PRAGMA query_only=OFF');
     for(final table in ['days','visits','pt_sessions','costs','events','bills']){
       store.execute('DELETE FROM $table WHERE dt<?',[cutoff]);
     }
     legacy.close();
     expect(legacy.list(day,search:'Carry Forward').single['id'],501);
     final first=dayKey(historyStart(day,months:24));
     expect(legacy.open(day).select('SELECT min(dt) AS first FROM days').single['first'],first);
     final classes=legacy.report(GymRequest(GymTopic.classes,'Older classes',period:'custom',start:first),day);
     expect(classes.rows.length,2);
   }finally{
     legacy.close();demoDirectory=previousDirectory;dir.deleteSync(recursive:true);
   }
 });
 test('Specific registration, Malayalam follow-up and PDF',(){
   final q=localGym('റജിസ്റ്റർ നമ്പർ 105 ഈ ആഴ്ച വന്നിട്ടുണ്ടോ?',null)!;
   expect(q.member,'105');expect(q.period,'week');expect(q.topic,GymTopic.attendance);
   final a=db.report(q,day);
   expect(a.rows.first.label,contains('Muhammad Shafeeq'));
   final fees=localGym('അയാളുടെ ഫീസ് അടച്ചോ?',q)!;
   expect(fees.member,'105');expect(fees.topic,GymTopic.fees);
   expect(db.report(fees,day).rows.length,greaterThanOrEqualTo(11));
   final pdf=localGym('അതിന്റെ PDF തരൂ',fees)!;
   expect(pdf.member,'105');expect(pdf.pdf,isTrue);expect(pdf.topic,GymTopic.fees);
   expect(()=>db.report(const GymRequest(GymTopic.profile,'bad',member:'999'),day),throwsException);
   expect(()=>db.report(const GymRequest(GymTopic.attendance,'bad',member:"1' OR 1=1"),day),throwsException);
 });
 test('Date, trainer, thresholds, comparison and empty results',(){
   final stats=db.report(const GymRequest(GymTopic.ranking,'top',period:'lastMonth',minimum:3,limit:5,trainer:'Maya'),day);
   expect(stats.rows.length,5);expect(stats.bars.last,greaterThanOrEqualTo(3));
   expect(db.report(const GymRequest(GymTopic.payments,'compare',period:'compare'),day).bars.length,2);
   expect(db.report(const GymRequest(GymTopic.attendance,'none',member:'17',period:'twoWeeks'),day).rows,isEmpty);
   expect(()=>db.report(const GymRequest(GymTopic.attendance,'bad',period:'custom',start:'2020-02-01'),day),throwsException);
 });
 test('Gemini function call dispatches audio to a filtered database query',()async{
   final api=GeminiGym(()async=>'mock',send:(url,headers,body)async{
     expect(body['contents'][0]['parts'][0]['inlineData']['mimeType'],'audio/wav');
     expect(jsonEncode(body),isNot(contains('Muhammad Shafeeq')));
     return {'candidates':[{'content':{'parts':[{'functionCall':{'name':'queryGym','args':{'topic':'attendance','member':'105','period':'lastMonth','ml':true,'pdf':true,'transcript':'കഴിഞ്ഞ മാസം'}}}]}}]};
   });
   final r=await api.understand('',Attachment('q','audio/wav',Uint8List(100)),null);
   expect(r.pdf&&r.malayalam,isTrue);
   final report=db.report(r,day);
   expect(report.rows.length,greaterThan(5));
   expect(report.rows.every((e)=>e.value.startsWith('2026-11')),isTrue);
 });
 test('All topics work and multipage PDF is generated',()async{
   for(final t in GymTopic.values){
     final result=db.report(GymRequest(t,t.title,member:[GymTopic.profile,GymTopic.pass].contains(t)?'105':''),day);
     expect(result.reply,isNotEmpty);
   }
   Directory('build/screens').createSync(recursive:true);
   for(final q in [const GymRequest(GymTopic.attendance,'November',member:'105',period:'lastMonth'),const GymRequest(GymTopic.members,'Roster'),const GymRequest(GymTopic.growth,'Growth')]){
     final result=await gymPdf(db.report(q,day));
     expect(ascii.decode(result.bytes.take(4).toList()),'%PDF');
     File('build/screens/gym-${q.topic.name}.pdf').writeAsBytesSync(result.bytes);
   }
 });
 testWidgets('Home opens chat and a real attendance list',(tester)async{
   final font=FontLoader('BrainSans')..addFont(rootBundle.load('assets/Regular.ttf'))..addFont(rootBundle.load('assets/Semibold.ttf'));
   await font.load();
   tester.view.physicalSize=const Size(376,820);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final key=GlobalKey();
   Future<void> capture(String name)async{
     await tester.pumpAndSettle();
     expect(tester.takeException(),isNull);
     await tester.runAsync(()async{
       final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
       final image=await b.toImage(pixelRatio:1.5);
       final data=await image.toByteData(format:ui.ImageByteFormat.png);
       Directory('build/screens').createSync(recursive:true);
       File('build/screens/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
       image.dispose();
     });
   }
   await tester.pumpWidget(ProviderScope(child:RepaintBoundary(key:key,child:MaterialApp(navigatorKey:router,theme:ThemeData(fontFamily:'BrainSans'),home:screen(8)))));
   await tester.pumpAndSettle();
   await tester.tap(find.text('Bilvok AI'));
   await capture('business-home');
   for(final pair in [('Trading','Monthly sales trend'),('Cleaning','Today’s cleaning schedule'),('Construction','Progress by site'),('Business Consultancy','Which cases are pending?'),('Grocery','What expires within a week?'),('Hotel','Which rooms are available?')]){
     await tester.scrollUntilVisible(find.text(pair.$1),140,scrollable:find.byType(Scrollable).first);await tester.pumpAndSettle();
     await tester.tap(find.text(pair.$1));await capture('business-${pair.$1}');
     expect(find.text('Open report  ↗'),findsNothing);
     await tester.scrollUntilVisible(find.text(pair.$2),130,scrollable:find.byType(Scrollable).first);await tester.pumpAndSettle();
     await tester.tap(find.text(pair.$2));await capture('report-${pair.$1}');
     expect(find.text('Save PDF'),findsOneWidget);
     router.currentState!.pop();await tester.pumpAndSettle();
     router.currentState!.pop();await tester.pumpAndSettle();
   }
   await tester.scrollUntilVisible(find.text('Gym Assistant & Desk'),130,scrollable:find.byType(Scrollable).first);await tester.pumpAndSettle();
   await tester.tap(find.text('Gym Assistant & Desk'));
   await capture('gym-chat');
   await tester.tap(find.text('Member desk'));await capture('member-desk');
   await tester.tap(find.text('Add member'));await tester.pumpAndSettle();
   await tester.enterText(find.byType(TextField).at(1),'A Test');
   await tester.enterText(find.byType(TextField).at(2),'000123456');
   await tester.tap(find.text('Confirm'));await tester.pumpAndSettle();
   expect(find.textContaining('#501  A Test'),findsOneWidget);
   router.currentState!.pop();await tester.pumpAndSettle();
   await tester.scrollUntilVisible(find.text('Did #105 visit this week?'),130,scrollable:find.byType(Scrollable).first);
   await tester.pumpAndSettle();
   await tester.tap(find.text('Did #105 visit this week?'));
   await capture('gym-checkins');
   expect(find.text('#105 Muhammad Shafeeq'),findsWidgets);
   expect(find.text('Save PDF'),findsOneWidget);
   await tester.tap(find.text('Ask another question'));await tester.pumpAndSettle();
   expect(find.text('Open report  ↗'),findsOneWidget);
   await tester.scrollUntilVisible(find.text('Six-month growth'),130,scrollable:find.byType(Scrollable).first);
   await tester.pumpAndSettle();
   await tester.tap(find.text('Six-month growth'));
   await capture('gym-growth');
   expect(find.text('Breakdown'),findsOneWidget);
   await tester.pumpWidget(const SizedBox.shrink());
 });
}
