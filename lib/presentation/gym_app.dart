import 'package:local_auth/local_auth.dart';
import 'package:health/health.dart' as fitness;
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:url_launcher/url_launcher.dart';
import '../data/member_portal.dart';
import '../data/member_reminders.dart';
import '../data/direct_gemini.dart';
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
part 'member_start.dart';
part 'member_style.dart';
part 'member_admin.dart';
part 'team_workspace.dart';
part 'member_page.dart';
part 'member_account.dart';
part 'member_club.dart';
part 'member_training.dart';
part 'member_voice.dart';

final _messages=GlobalKey<ScaffoldMessengerState>();
void say(Object message){
  _messages.currentState?..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(cleanError(message))));
}
class GymApp extends StatelessWidget {
  const GymApp({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(
    title:gymDisplayName,
    debugShowCheckedModeBanner:false,
    scaffoldMessengerKey:_messages,
    theme:ironTheme(),
    home:const MemberStart(),
  );
}
