import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import '../application/club_service.dart';
import '../application/gym_providers.dart' show gymSpeechProvider;
import '../application/providers.dart';
import '../data/gym_connection.dart';
import '../data/session_microphone.dart';
import '../domain/club.dart';
import '../domain/gym_workspace.dart';
import '../domain/models.dart';
import '../domain/voice.dart';
import 'gym_widgets.dart';
part 'gym_entry.dart';
part 'club.dart';
part 'voice_session.dart';
part 'gym_key.dart';

final _messages=GlobalKey<ScaffoldMessengerState>();
void say(Object message){
  _messages.currentState?..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(cleanError(message))));
}
class GymApp extends StatelessWidget {
  const GymApp({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(
    title:'Bilvok Gym',
    debugShowCheckedModeBanner:false,
    scaffoldMessengerKey:_messages,
    theme:ThemeData(useMaterial3:true,fontFamily:'BrainSans',colorSchemeSeed:const Color(0xff175c51),scaffoldBackgroundColor:paper),
    home:const GymEntry(),
  );
}
