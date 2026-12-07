import 'dart:convert';
import 'models.dart';

class EditWorkspace {
  const EditWorkspace();
  Workspace save(Workspace w,Memory m,Reminder? r){
    final notes=[m,...w.notes.where((n)=>n.id!=m.id)];
    return w.copy(notes:notes,tasks:[if(r!=null)r,...w.tasks.where((t)=>t.note!=m.id||t.done)]);
  }
  Workspace toggle(Workspace w,String id){
    final t=w.task(id);
    if(t==null)return w;
    final next=t.done?null:t.next;
    return w.copy(tasks:[
      for(final r in w.tasks)if(r.id!=id)r else r.copy(done:!r.done,repeat:next==null?r.repeat:'Never'),
      if(next!=null)Reminder(id:newId(),title:t.title,due:next,repeat:t.repeat,note:t.note,notify:t.notify)
    ]);
  }
  Workspace remove(Workspace w,String id)=>w.copy(notes:w.notes.where((n)=>n.id!=id).toList(),
    tasks:w.tasks.where((t)=>t.note!=id).toList(),answers:w.answers.where((a)=>!a.sources.contains(id)).toList());
}

class AskMemories {
  final Intelligence api;
  const AskMemories(this.api);
  Future<Answer> call(Workspace w,String question,{String only=''})async{
    if(!w.flag('chat',true))throw Exception('Enable memory answers in Privacy.');
    if(question.trim().isEmpty)throw Exception('Enter a question.');
    final words=question.toLowerCase().split(RegExp(r'\s+')).where((e)=>e.length>2).toSet();
    final notes=w.notes.where((m)=>only.isEmpty||m.id==only).toList();
    if(notes.isEmpty)throw Exception('Save a memory first.');
    int score(Memory m)=>words.where((word)=>m.searchable.contains(word)).length;
    notes.sort((a,b){final diff=score(b).compareTo(score(a));return diff==0?b.created.compareTo(a.created):diff;});
    final context=notes.take(30).map((m)=>{'id':m.id,'title':m.title.substring(0,m.title.length.clamp(0,100).toInt()),
      'body':m.body.substring(0,m.body.length.clamp(0,1500).toInt()),'created':iso(m.created)}).toList();
    final j=await api.request({'kind':'chat','notes':context,'question':question,'now':iso(DateTime.now()),'language':w.value('language','English')});
    return Answer(newId(),question,j['answer'],List<String>.from(j['sources']).where((id)=>context.any((n)=>n['id']==id)).toSet().toList());
  }
}

class ExtractMemory {
  final Intelligence api;
  const ExtractMemory(this.api);
  Future<Json> call(Workspace w,{Attachment? file,String text=''})async{
    final setting=file==null?'chat':file.mime.startsWith('audio/')?'voice':'files';
    if(!w.flag(setting,setting!='files'))throw Exception('Enable this input in AI preferences first.');
    if(file==null&&text.trim().isEmpty)throw Exception('Add text to analyse.');
    if(file!=null&&file.bytes.length>8388608)throw Exception('Choose a file under 8 MB.');
    return api.request({'kind':file==null?'text':'extract','language':w.value('voiceLanguage','Auto'),'now':iso(DateTime.now()),
      if(file!=null)...{'mime':file.mime,'data':base64Encode(file.bytes)} else 'question':text});
  }
}
