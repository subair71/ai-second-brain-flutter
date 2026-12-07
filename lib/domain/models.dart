import 'dart:typed_data';

typedef Json = Map<String,dynamic>;
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String iso(DateTime d) => d.toIso8601String().substring(0,16);
bool sameDay(DateTime a, DateTime b) => a.year==b.year && a.month==b.month && a.day==b.day;

class Memory {
  final String id, title, body, type, folder, translation, attachment, tags;
  final bool pinned;
  final DateTime created;
  const Memory({required this.id,required this.title,required this.body,required this.created,
    this.type='Text',this.folder='Personal',this.translation='',this.attachment='',this.tags='',this.pinned=false});
  factory Memory.from(Json j)=>Memory(id:j['id'],title:j['title'],body:j['body'],created:DateTime.parse(j['created']),
    type:j['type'],folder:j['folder'],translation:j['translation'],attachment:j['attachment'],tags:j['tags'],pinned:j['pinned']);
  Json get json=>{'id':id,'title':title,'body':body,'type':type,'folder':folder,'created':created.toIso8601String(),
    'translation':translation,'attachment':attachment,'tags':tags,'pinned':pinned};
  String get searchable=>'$title $body $tags $translation $folder'.toLowerCase();
}

class Reminder {
  final String id, title, note, repeat;
  final DateTime due;
  final bool notify, done;
  const Reminder({required this.id,required this.title,required this.due,this.note='',this.repeat='Never',this.notify=true,this.done=false});
  Reminder copy({DateTime? due,bool? done,String? repeat,String? note})=>Reminder(id:id,title:title,
    due:due??this.due,done:done??this.done,repeat:repeat??this.repeat,note:note??this.note,notify:notify);
  Json get json=>{'id':id,'title':title,'due':due.toIso8601String(),'note':note,'repeat':repeat,'notify':notify,'done':done};
  factory Reminder.from(Json j)=>Reminder(id:j['id'],title:j['title'],due:DateTime.parse(j['due']),note:j['note'],
    repeat:j['repeat'],notify:j['notify'],done:j['done']);
  DateTime? get next {
    DateTime days(int n)=>DateTime(due.year,due.month,due.day+n,due.hour,due.minute);
    switch(repeat){
      case 'Daily':return days(1);
      case 'Weekly':return days(7);
      case 'Weekdays':return days(due.weekday==5?3:due.weekday==6?2:1);
      case 'Monthly':
        final last=DateTime(due.year,due.month+2,0).day;
        return DateTime(due.year,due.month+1,due.day>last?last:due.day,due.hour,due.minute);
      default:return null;
    }
  }
}

class Answer {
  final String id, question, text;
  final List<String> sources;
  const Answer(this.id,this.question,this.text,this.sources);
  Json get json=>{'id':id,'q':question,'text':text,'sources':sources};
  factory Answer.from(Json j)=>Answer(j['id'],j['q'],j['text'],List<String>.from(j['sources']));
}

class Workspace {
  final List<Memory> notes;
  final List<Reminder> tasks;
  final List<Answer> answers;
  final Json settings;
  const Workspace({this.notes=const [],this.tasks=const [],this.answers=const [],this.settings=const {}});
  bool flag(String key,[bool fallback=false])=>settings[key] as bool? ?? fallback;
  String value(String key,[String fallback=''])=>settings[key] as String? ?? fallback;
  List<Reminder> get upcoming=>tasks.where((t)=>!t.done).toList()..sort((a,b)=>a.due.compareTo(b.due));
  Memory? note(String id)=>notes.where((m)=>m.id==id).firstOrNull;
  Reminder? task(String id)=>tasks.where((t)=>t.id==id).firstOrNull;
  Reminder? linked(String id)=>tasks.where((t)=>t.note==id&&!t.done).firstOrNull;
  Workspace copy({List<Memory>? notes,List<Reminder>? tasks,List<Answer>? answers,Json? settings})=>
    Workspace(notes:notes??this.notes,tasks:tasks??this.tasks,answers:answers??this.answers,settings:settings??this.settings);
  Json get json=>{'notes':notes.map((e)=>e.json).toList(),'tasks':tasks.map((e)=>e.json).toList(),
    'answers':answers.map((e)=>e.json).toList(),'settings':settings};
  factory Workspace.from(Json j)=>Workspace(notes:(j['notes'] as List).cast<Json>().map(Memory.from).toList(),
    tasks:(j['tasks'] as List).cast<Json>().map(Reminder.from).toList(),
    answers:(j['answers'] as List).cast<Json>().map(Answer.from).toList(),settings:j['settings']);
}

class Attachment {
  final String name,mime;
  final Uint8List bytes;
  const Attachment(this.name,this.mime,this.bytes);
}

abstract interface class Store {
  Future<Workspace> read();
  Future<void> write(Workspace state);
  Future<String> attach(Attachment file);
  Future<Attachment> load(String path);
  Future<void> remove(String path);
  Future<void> clear();
}
abstract interface class Intelligence {Future<Json> request(Json payload);}
abstract interface class Alarms {Future<void> sync(Workspace state);}
abstract interface class Identity {Future<void> sendCode(String email);Future<void> verify(String email,String code);}
abstract interface class Plans {Future<String> restore();Future<String> purchase(String plan);Future<Map<String,String>> prices();}
