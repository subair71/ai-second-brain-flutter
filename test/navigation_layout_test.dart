import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:second_brain/presentation/app.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{
    final font=FontLoader('BrainSans')..addFont(rootBundle.load('assets/Regular.ttf'))..addFont(rootBundle.load('assets/Semibold.ttf'));
    await font.load();
  });
  for(final id in [8,9,21,29,33]){
    testWidgets('Tab $id preserves content and keeps navigation at the bottom',(tester)async{
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.physicalSize=const Size(688,1536);
      tester.view.devicePixelRatio=2;
      tester.view.padding=const FakeViewPadding(top:64,bottom:40);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(ProviderScope(child:MaterialApp(navigatorKey:router,
        theme:ThemeData(fontFamily:'BrainSans'),home:screen(id))));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      expect(tester.getCenter(find.text('Home').last).dy,greaterThan(650));
      expect(tester.getSize(find.byType(ListView).first).height,greaterThan(300));
      if(id==8||id==9){
        final settings=find.text('Settings');
        expect(settings.hitTestable(),findsOneWidget);
        await tester.tap(settings);
        await tester.pumpAndSettle();
        final key=find.text('Gemini API key');
        await tester.scrollUntilVisible(key,160,scrollable:find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        await tester.tap(key);
        await tester.pumpAndSettle();
        expect(find.text('Test & save'),findsOneWidget);
        expect(tester.takeException(),isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
