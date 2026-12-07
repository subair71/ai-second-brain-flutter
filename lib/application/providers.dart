import 'dart:async';
import 'package:path_provider/path_provider.dart';
import '../data/desk.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/adapters.dart';
import '../data/device.dart';
import '../data/direct_gemini.dart';
import '../domain/models.dart';
import '../domain/use_cases.dart';

final vaultProvider=Provider((ref)=>const FlutterSecureStorage());
final storeProvider=Provider<Store>((ref)=>DeviceStore(ref.watch(vaultProvider)));
final geminiKeysProvider=Provider((ref)=>GeminiKeys(ref.watch(vaultProvider)));
final intelligenceProvider=Provider<Intelligence>((ref)=>DirectGemini(ref.watch(geminiKeysProvider).read));
final identityProvider=Provider<Identity>((ref)=>EmailIdentity());
final plansProvider=Provider<Plans>((ref)=>StorePlans());
final pricesProvider=FutureProvider((ref)=>ref.watch(plansProvider).prices());
final deviceProvider=Provider((ref){
  final d=Device();ref.onDispose(d.dispose);return d;
});
final tappedAlarm=StateProvider<String?>((ref)=>null);
final alarmsProvider=Provider<Alarms>((ref)=>DeviceAlarms((id)=>ref.read(tappedAlarm.notifier).state=id));
final editProvider=Provider((ref)=>const EditWorkspace());
final askProvider=Provider((ref)=>AskMemories(ref.watch(intelligenceProvider)));
final extractProvider=Provider((ref)=>ExtractMemory(ref.watch(intelligenceProvider)));
final workspaceProvider=NotifierProvider<WorkspaceController,Workspace>(WorkspaceController.new);
final lockedProvider=StateProvider((ref)=>false);
final entryProvider=FutureProvider<int>((ref)async{
  final w=await ref.watch(storeProvider).read();
  demoDirectory=(await getApplicationSupportDirectory()).path;
  ref.read(workspaceProvider.notifier).hydrate(w);
  final alarms=ref.read(alarmsProvider);
  if(alarms is DeviceAlarms){
    try{final launch=await alarms.initialize();if(launch!=null)ref.read(tappedAlarm.notifier).state=launch;}catch(_){}
  }
  if(w.flag('lock'))ref.read(lockedProvider.notifier).state=true;
  return 51;
});

class WorkspaceController extends Notifier<Workspace> {
  @override Workspace build()=>const Workspace();
  void hydrate(Workspace value)=>state=value;
  Future<void> _queue=Future.value();
  Future<void> change(Workspace Function(Workspace) edit,{bool alarms=false}){
    final job=_queue.then((_)async{
      final next=edit(state);
      await ref.read(storeProvider).write(next);
      state=next;
      if(alarms)await ref.read(alarmsProvider).sync(next);
    });
    _queue=job.catchError((Object _){});return job;
  }
  Future<void> prefs(Json values,{bool alarms=false})=>change((w)=>w.copy(settings:{...w.settings,...values}),alarms:alarms);
  Future<void> saveNote(Memory m,Reminder? alarm)=>change((w)=>ref.read(editProvider).save(w,m,alarm),alarms:true);
  Future<void> deleteNote(Memory m)async{
    await change((w)=>ref.read(editProvider).remove(w,m.id),alarms:true);
    await ref.read(storeProvider).remove(m.attachment);
  }
  Future<void> saveTask(Reminder t)=>change((w)=>w.copy(tasks:[t,...w.tasks.where((r)=>r.id!=t.id)]),alarms:true);
  Future<void> deleteTask(String id)=>change((w)=>w.copy(tasks:w.tasks.where((t)=>t.id!=id).toList()),alarms:true);
  Future<void> toggle(String id)=>change((w)=>ref.read(editProvider).toggle(w,id),alarms:true);
  Future<Answer> ask(String question,String only)async{
    final answer=await ref.read(askProvider)(state,question,only:only);
    await change((w)=>w.copy(answers:[answer,...w.answers]));return answer;
  }
  Future<void> erase()async{
    await _queue;
    await ref.read(alarmsProvider).sync(const Workspace());
    await ref.read(storeProvider).clear();
    state=const Workspace();
  }
  Future<bool> export({required bool notes,required bool files,required bool chats})async{
    final data=<String,dynamic>{if(notes)'notes':state.json['notes'],if(notes)'tasks':state.json['tasks'],if(chats)'answers':state.json['answers']};
    if(files){
      final entries=<Json>[];
      for(final n in state.notes.where((n)=>n.attachment.isNotEmpty)){
        final f=await ref.read(storeProvider).load(n.attachment);
        entries.add({'id':n.attachment,'name':f.name,'mime':f.mime,'data':base64Encode(f.bytes)});
      }
      data['attachments']=entries;
    }
    return ref.read(deviceProvider).export(utf8.encode(jsonEncode(data)));
  }
}

final recordingProvider=StateProvider.autoDispose<int>((ref)=>0);
final attachmentProvider=FutureProvider.autoDispose.family<Attachment,String>((ref,id)=>ref.watch(storeProvider).load(id));
final choiceProvider=StateProvider.autoDispose.family<String,String>((ref,key)=>key.split('|').last);
final toggleProvider=StateProvider.autoDispose.family<bool,String>((ref,key)=>key.endsWith('|1'));
final searchProvider=StateProvider<String>((ref)=>'');
final filterProvider=StateProvider<Json>((ref)=>{});
final dateProvider=StateProvider<DateTime>((ref)=>DateTime.now().add(const Duration(hours:1)));
final repeatProvider=StateProvider<String>((ref)=>'Never');
final dayProvider=StateProvider<DateTime>((ref)=>DateTime.now());
final selectedPlan=StateProvider<String>((ref)=>'Premium');
final jobProvider=StateProvider<bool>((ref)=>false);
