import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:second_brain/application/providers.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/data/device.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/data/voice_ai.dart';
import 'package:second_brain/data/business_ai.dart';
import 'package:second_brain/data/business_store.dart';
import 'package:second_brain/presentation/app.dart';

class FakeDevice extends Device{
 @override Future<void> start()async{}
 @override Future<Attachment> stop()async=>Attachment('test','audio/wav',Uint8List(160));
}
class Silent extends GymSpeaker{
 @override Future<void> sayText(String words,bool ml)async{}
 @override Future<void> stop()async{}
}
void main(){
 testWidgets('Voice screen reviews, cancels, then confirms one stock change',(t)async{
   final font=FontLoader('BrainSans')..addFont(rootBundle.load('assets/Regular.ttf'))..addFont(rootBundle.load('assets/Semibold.ttf'));
   await font.load();
   t.view.physicalSize=const Size(375,812);t.view.devicePixelRatio=1;
   addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
   FlutterSecureStorage.setMockInitialValues({'direct_gemini_key_v1':'mock'});
   final db=BusinessStore(Sector.grocery);addTearDown(db.close);
   int stock()=>db.list(DateTime.now(),search:'Rice').single['level'];
   final start=stock();
   final api=BusinessPlanner(Sector.grocery,()async=>'mock',send:(url,h,b)async=>{'candidates':[{'content':{'parts':[{'functionCall':{'name':'prepareChange','args':{'action':'Restock','quantity':12,'target':'Rice','transcript':'Restock rice by 12 units','ml':false}}}]}}]});
   var answer='cancel';
   final reader=GeminiDecision(()async=>'mock',send:(url,h,b)async=>{'candidates':[{'finishReason':'STOP','content':{'parts':[{'text':answer}]}}]});
   final key=GlobalKey();
   await t.pumpWidget(ProviderScope(overrides:[
     deviceProvider.overrideWithValue(FakeDevice()),gymSpeechProvider.overrideWithValue(Silent()),
     sectorData(Sector.grocery).overrideWithValue(db),sectorAI(Sector.grocery).overrideWithValue(api),
     voiceDecision.overrideWithValue(reader)
   ],child:RepaintBoundary(key:key,child:MaterialApp(navigatorKey:router,scaffoldMessengerKey:messenger,theme:ThemeData(fontFamily:'BrainSans'),home:screen(49,Sector.grocery)))));
   await t.pumpAndSettle();
   Future<void> speak(String button)async{
     await t.tap(find.text(button));await t.pumpAndSettle();
     await t.tap(find.text('Stop & send'));await t.pumpAndSettle();
     expect(t.takeException(),isNull);
   }
   await speak('Tap to speak');
   expect(find.text('Review change'),findsOneWidget);expect(stock(),start);
   await t.runAsync(()async{
     final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
     final image=await b.toImage(pixelRatio:1.5);
     final data=await image.toByteData(format:ui.ImageByteFormat.png);
     Directory('build/screens').createSync(recursive:true);
     File('build/screens/voice-review.png').writeAsBytesSync(data!.buffer.asUint8List());
     image.dispose();
   });
   await speak('Speak confirmation');expect(stock(),start);
   await speak('Tap to speak');
   answer='do not confirm';
   await speak('Speak confirmation');expect(stock(),start);
   answer='സ്ഥിരീകരിക്കുക';
   await speak('Speak confirmation');expect(stock(),start+12);
   expect(find.textContaining('Saved · Restock'),findsOneWidget);
   await t.pumpWidget(const SizedBox.shrink());
 });
}
