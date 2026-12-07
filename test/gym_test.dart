import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/data/gym_ai.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/presentation/app.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 const db=DemoGym();
 GymReport demo(GymTopic topic)=>db.report(GymRequest(topic,topic.title),DateTime.now());
 test('Gym balances and local follow ups',(){
   expect(GymTopic.values.length,18);
   expect(demo(GymTopic.arrivals).rows.length,9);
   expect(demo(GymTopic.departures).rows.length+demo(GymTopic.inside).rows.length,9);
   expect(demo(GymTopic.dues).amount,1500);
   expect(demo(GymTopic.payments).amount,5400);
   expect(localGym('Who checked out?',null)?.topic,GymTopic.departures);
   expect(localGym('ഇന്ന് ആരൊക്കെ വന്നു?',null)?.topic,GymTopic.arrivals);
   expect(localGym('അതിന്റെ PDF തരൂ',GymTopic.inside)?.topic,GymTopic.inside);
   expect(localGym('yesterday checkins',null),isNull);
 });
 test('Gemini receives audio and intent only',()async{
   final api=GeminiGym(()async=>'mock',send:(url,headers,body)async{
     expect(body['contents'][0]['parts'][0]['inlineData']['mimeType'],'audio/wav');
     expect(jsonEncode(body),isNot(contains('Asha Nair')));
     return {'candidates':[{'content':{'parts':[{'text':jsonEncode({'topic':'departures','ml':true,'pdf':true,'transcript':'പോയവർ'})}]}}]};
   });
   final r=await api.understand('',Attachment('q','audio/wav',Uint8List(100)),null);
   expect(r.topic,GymTopic.departures);expect(r.pdf&&r.malayalam,isTrue);
 });
 test('All reports create PDFs locally',()async{
   for(final t in GymTopic.values){
     final result=await gymPdf(demo(t));
     expect(ascii.decode(result.bytes.take(4).toList()),'%PDF');
     if(t==GymTopic.attendance){
       Directory('build/screens').createSync(recursive:true);
       File('build/screens/gym-attendance.pdf').writeAsBytesSync(result.bytes);
     }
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
   await tester.tap(find.text('Gym Assistant'));
   await capture('gym-chat');
   await tester.ensureVisible(find.text('Who checked in today?'));
   await tester.pumpAndSettle();
   await tester.tap(find.text('Who checked in today?'));
   await capture('gym-checkins');
   expect(find.text('Asha Nair'),findsOneWidget);
   expect(find.text('Save PDF'),findsOneWidget);
   await tester.tap(find.text('Ask another question'));await tester.pumpAndSettle();
   expect(find.text('Open report  ↗'),findsOneWidget);
   await tester.pumpWidget(const SizedBox.shrink());
 });
}
