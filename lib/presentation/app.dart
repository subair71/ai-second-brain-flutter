import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/club.dart';
import '../application/club_service.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import '../domain/models.dart';
import '../application/providers.dart';
import '../domain/gym.dart';
import '../application/gym_providers.dart';
import '../domain/business.dart';
import '../domain/voice.dart';
import '../data/session_microphone.dart';
import '../domain/gym_workspace.dart';
import '../data/gym_connection.dart';
import 'gym_app.dart';
export 'gym_app.dart' show ClubPage, ClubShell, VoiceSessionView, VoicePhase, GymEntry;
import 'gym_widgets.dart';
export 'gym_widgets.dart';
part 'business.dart';
part 'desk.dart';
part 'gym.dart';
part 'gym_overview.dart';
part 'gym_voice.dart';
part 'ui.dart';
part 'entry.dart';
part 'memories.dart';
part 'assistant.dart';
part 'reminders.dart';
part 'account.dart';

final router=GlobalKey<NavigatorState>();
final messenger=GlobalKey<ScaffoldMessengerState>();
void say(Object text){
  messenger.currentState?..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(text.toString().replaceFirst('Exception: ',''))));
}
Future<void> run(WidgetRef ref,Future<void> Function() action)async{
  final scope=ProviderScope.containerOf(ref.context,listen:false);
  if(scope.read(jobProvider))return;
  scope.read(jobProvider.notifier).state=true;
  try{await action();}catch(e){say(e);}finally{scope.read(jobProvider.notifier).state=false;}
}
void go(int page,[Object? data]){
  final route=MaterialPageRoute<void>(settings:RouteSettings(name:'screen/$page'),builder:(_)=>screen(page,data));
  if([1,9,21,29,33].contains(page)&&data==null){
    router.currentState!.pushAndRemoveUntil(route,(_)=>false);
  }else{router.currentState!.push(route);}
}
void back([int fallback=9]){
  final n=router.currentState!;
  if(n.canPop()){n.pop();}else{go(fallback);}
}
void openTask([Reminder? t]){
  final context=router.currentContext!;
  final c=ProviderScope.containerOf(context,listen:false);
  c.read(dateProvider.notifier).state=t?.due??DateTime.now().add(const Duration(hours:1));
  c.read(repeatProvider.notifier).state=t?.repeat??'Never';
  go(35,t);
}
class BrainApp extends ConsumerWidget {
  const BrainApp({super.key});
  @override Widget build(BuildContext context,WidgetRef ref){
    return MaterialApp(navigatorKey:router,scaffoldMessengerKey:messenger,debugShowCheckedModeBanner:false,
      theme:ThemeData(useMaterial3:true,fontFamily:'BrainSans',colorScheme:ColorScheme.fromSeed(seedColor:purple),
        scaffoldBackgroundColor:paper,textTheme:ThemeData.light().textTheme.apply(fontFamily:'BrainSans',bodyColor:ink,displayColor:ink)),
      title:'Bilvok Gym',home:const GymEntry());
  }
}

Widget screen(int id,[Object? data])=>switch(id){
  1=>const EntryPage(1),2=>const EntryPage(2),3=>const EntryPage(3),4=>EntryPage(4,data),
  5=>EntryPage(5,data),6=>EntryPage(6,data),7=>const EntryPage(7),8=>const EntryPage(8),
  9=>const Dashboard(9),10=>const Dashboard(10),11=>const Dashboard(11),12=>const Dashboard(12),
  13=>const RecorderPage(),14=>NoteEditor(14,data),15=>NoteEditor(15,data),16=>SavedPage(data),
  17=>ImportPage(false,data),18=>NoteEditor(18,data),19=>ImportPage(true,data),20=>NoteEditor(20,data),
  21=>const LibraryPage(21),22=>const LibraryPage(22),23=>LibraryPage(23,data),24=>NoteDetails(data),
  25=>NoteEditor(25,data),26=>const LibraryPage(26),27=>const LibraryPage(27),28=>const LibraryPage(28),
  29=>AssistantPage(29,data),30=>AssistantPage(30,data),31=>const AssistantPage(31),32=>AssistantPage(32,data),
  33=>const AgendaPage(33),34=>const AgendaPage(34),35=>AgendaPage(35,data),36=>const AgendaPage(36),
  37=>const AgendaPage(37),38=>AgendaPage(38,data),39=>const AgendaPage(39),
  40=>const AccountPage(40),41=>const AccountPage(41),42=>const AccountPage(42),43=>const AccountPage(43),
  44=>const AccountPage(44),45=>const AccountPage(45),46=>const AccountPage(46),47=>const AccountPage(47),48=>const AccountPage(48),
  49=>GymChat(sector:data as Sector? ??Sector.gym),50=>gymDetails(data),51=>const BusinessHome(),
  _=>throw ArgumentError.value(id)
};
