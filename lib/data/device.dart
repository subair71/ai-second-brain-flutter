import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:file_picker/file_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../domain/models.dart';
import 'session_microphone.dart';

class Device implements MicrophoneInput {
  AudioRecorder? _recorder;
  AudioRecorder get recorder=>_recorder??=AudioRecorder();
  late final sessionMic = SessionMicrophone(this);
  Stream<double> get levels => recorder.onAmplitudeChanged(const Duration(milliseconds:120))
      .map((sample) => ((sample.current + 60) / 60).clamp(0.0,1.0).toDouble());
  Future<void> discard() => recorder.cancel();
  AudioPlayer? _player;
  AudioPlayer get player=>_player??=AudioPlayer();
  Future<bool> verify()=>LocalAuthentication().authenticate(localizedReason:'Unlock your Second Brain workspace',
    options:const AuthenticationOptions(stickyAuth:true));
  Future<Attachment?> pick(bool pdf)async{
    final r=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:pdf?['pdf']:['png','jpg','jpeg','webp']);
    if(r==null)return null;
    final f=r.files.single;
    if(f.size>8388608)throw Exception('Choose a file under 8 MB.');
    final mime=const {'pdf':'application/pdf','png':'image/png','jpg':'image/jpeg','jpeg':'image/jpeg','webp':'image/webp'}[f.extension?.toLowerCase()];
    if(mime==null)throw Exception('Unsupported file.');
    return Attachment(f.name,mime,f.bytes??await File(f.path!).readAsBytes());
  }
  Future<void> start()async{
    if(!await recorder.hasPermission())throw Exception('Allow microphone access in system settings.');
    final dir=await getTemporaryDirectory();
    await recorder.start(const RecordConfig(encoder:AudioEncoder.wav,sampleRate:16000,numChannels:1),path:'${dir.path}/brain-${newId()}.wav');
  }
  Future<Attachment> stop()async{
    final path=await recorder.stop();
    if(path==null)throw Exception('Recording unavailable.');
    final f=File(path);
    try{return Attachment('Voice note','audio/wav',await f.readAsBytes());}
    finally{if(await f.exists())await f.delete();}
  }
  Future<void> play(Attachment a)=>player.play(BytesSource(a.bytes,mimeType:a.mime));
  Future<bool> saveFile(Attachment f)async=>(await FilePicker.platform.saveFile(fileName:f.name,bytes:f.bytes))!=null;
  Future<bool> export(Uint8List bytes)async=>(await FilePicker.platform.saveFile(fileName:'second-brain.json',bytes:bytes))!=null;
  Future<void> dispose()async{await _recorder?.dispose();await _player?.dispose();}
}

class DeviceAlarms implements Alarms {
  final plugin=FlutterLocalNotificationsPlugin();
  final void Function(String) open;
  DeviceAlarms(this.open);
  bool ready=false;
  Future<String?> initialize()async{
    if(ready)return null;
    await plugin.initialize(const InitializationSettings(android:AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS:DarwinInitializationSettings(requestAlertPermission:false,requestBadgePermission:false,requestSoundPermission:false)),
      onDidReceiveNotificationResponse:(r){if(r.payload!=null)open(r.payload!);});
    ready=true;
    final launch=await plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp==true?launch?.notificationResponse?.payload:null;
  }
  @override Future<void> sync(Workspace w)async{
    await initialize();
    await plugin.cancelAll();
    if(!w.flag('alerts',true))return;
    final entries=w.upcoming.where((r)=>r.notify&&r.due.isAfter(DateTime.now())).take(55);
    if(entries.isEmpty&&!w.flag('brief'))return;
    await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert:true,sound:true);
    final vibration=w.flag('vibration',true);
    final details=NotificationDetails(android:AndroidNotificationDetails(vibration?'tasks_v1':'tasks_quiet','Reminders',
      importance:Importance.high,priority:Priority.high,enableVibration:vibration),iOS:const DarwinNotificationDetails());
    var index=0;
    for(final r in entries){
      await plugin.zonedSchedule(++index,'Reminder',w.flag('hide',true)?'Open Second Brain to view':r.title,
        tz.TZDateTime.from(r.due,tz.UTC),details,androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,payload:r.id);
    }
    if(w.flag('brief')){
      final now=DateTime.now(),time=w.value('briefTime','08:00').split(':');
      var due=DateTime(now.year,now.month,now.day,int.parse(time.first),int.parse(time.last));
      if(due.isBefore(now))due=due.add(const Duration(days:1));
      await plugin.zonedSchedule(100,'Morning brief','Review your day',tz.TZDateTime.from(due,tz.UTC),details,
        androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,payload:'brief',matchDateTimeComponents:DateTimeComponents.time);
    }
  }
}
