import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/application/providers.dart';
import 'package:second_brain/presentation/app.dart';
import 'package:second_brain/domain/models.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{
    final font=FontLoader('BrainSans')..addFont(rootBundle.load('assets/Regular.ttf'))..addFont(rootBundle.load('assets/Semibold.ttf'));
    await font.load();
  });
  for(var index=1;index<=48;index++){
    final id=index;
    testWidgets('Native screen $id',(tester)async{
      tester.view.physicalSize=const Size(406,864);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final now=DateTime.now();
      final note=Memory(id:'a',title:'Invoice for Derick',body:'Send Derick the invoice today at 11 AM.',type:'Voice',folder:'Work',created:now);
      final task=Reminder(id:'r',title:'Send invoice to Derick',note:'a',due:DateTime(now.year,now.month,now.day,11));
      const answer=Answer('chat','What should I send?','Send the invoice to Derick.',['a']);
      final state=Workspace(notes:[note],tasks:[task],answers:[answer],settings:const {'name':'Subair','email':'subair@example.com'});
      final container=ProviderContainer(overrides:[pricesProvider.overrideWith((ref)async=><String,String>{})]);
      addTearDown(container.dispose);
      container.read(workspaceProvider.notifier).hydrate(state);
      final Object? arg=switch(id){
        4=>'subair@example.com',16||24||25=>note,23=>'Work',30=>answer,32=>'What should I send?',35||38=>task,_=>null};
      final key=GlobalKey();
      await tester.pumpWidget(UncontrolledProviderScope(container:container,child:MaterialApp(
        theme:ThemeData(fontFamily:'BrainSans'),home:RepaintBoundary(key:key,child:screen(id,arg)))));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      await tester.runAsync(()async{
        final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image=await boundary.toImage(pixelRatio:1.5);
        final data=await image.toByteData(format:ui.ImageByteFormat.png);
        final path=Directory('build/screens')..createSync(recursive:true);
        File('${path.path}/screen-${id.toString().padLeft(2,"0")}.png').writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
