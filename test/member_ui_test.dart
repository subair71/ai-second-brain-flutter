import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/data/member_portal.dart';
import 'package:second_brain/presentation/gym_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Sample portal renders reference screens at phone width', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final loader = FontLoader('BrainSans')
      ..addFont(rootBundle.load('assets/Regular.ttf'))
      ..addFont(rootBundle.load('assets/Semibold.ttf'));
    await loader.load();
    for (final pair in [
      ('IronMalayalam', ['NotoSansMalayalam-Regular.ttf']),
      ('IronSerif', ['PlayfairDisplay_700Bold.ttf']),
      ('IronSans', ['Inter_400Regular.ttf', 'Inter_700Bold.ttf']),
    ]) {
      final font = FontLoader(pair.$1);
      for (final file in pair.$2) {
        font.addFont(rootBundle.load('assets/type/$file'));
      }
      await font.load();
    }
    final model = MemberPortal(true);
    await model.open();
    for (final screen in [
      'Home',
      'Classes',
      'Workout',
      'Progress',
      'Profile',
      'plans',
      'nutrition',
      'store',
      'attendance',
      'library',
      'trainer',
      'payments',
      'goals',
      'support',
      'class',
      'challenges',
      'chat',
      'rewards',
      'measurements',
      'notifications',
      'settings',
      'devices',
      'Staff',
      'Admin',
      'Owner',
    ]) {
      final team = ['Staff','Admin','Owner'].contains(screen);
      model.role = team ? screen.toLowerCase() : 'member';
      if(team) model.data['name'] = 'Demo member';
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ironTheme(),
            home: RepaintBoundary(
              key: key,
              child: team ? TeamWorkspace(model, key:ValueKey(screen), onLogout:() async {}) : MemberPage(model, key: ValueKey(screen), section: screen),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: screen);
      if ([
        'Home',
        'Classes',
        'Progress',
        'plans',
        'nutrition',
        'Profile', 'Owner', 'Admin', 'Staff',
      ].contains(screen)) {
        await tester.runAsync(() async {
          final im =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1.5);
          final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('build/ironpulse')..createSync(recursive: true);
          File('${dir.path}/$screen.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          im.dispose();
        });
      }
    }
    final before = model.data['water'][model.today];
    await model.change('water');
    final restored = MemberPortal(true);
    await restored.open();
    expect(restored.data['water'][model.today], before + 250);
  });
}
