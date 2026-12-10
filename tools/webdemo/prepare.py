"""Prepare an isolated Flutter web target from the native business screens."""
import pathlib,shutil
root=pathlib.Path.cwd()
src=root/'tools/webdemo'
out=root/'web_target'
out.mkdir(exist_ok=True)
def get(p):return (root/p).read_text()
def put(p,s):
 f=out/p;f.parent.mkdir(parents=True,exist_ok=True);f.write_text(s)
def copy(p):put(p,get(p))
def between(s,a,b,new=''):return s[:s.index(a)]+new+s[s.index(b,s.index(a)):]
# This assembled package must be analyzed independently of the source templates.
put('analysis_options.yaml', 'analyzer: {}\n')
shutil.copytree('assets',out/'assets',dirs_exist_ok=True)
for p in ['domain/club','domain/gym_workspace','data/gym_connection','presentation/gym_entry','presentation/club','application/club_service','domain/models','domain/voice','domain/business','domain/gym','data/review','data/voice_ai','data/gym_ai','data/business_ai','application/gym_providers','application/desk_filters','data/session_microphone','presentation/desk','presentation/gym_overview','presentation/gym_voice','presentation/voice_session']:
 copy('lib/'+p+'.dart')
put('pubspec.yaml',between(get('pubspec.yaml'),'  path_provider:','dev_dependencies:',"""  sqlite3: 2.7.5
  pdf: 3.11.3
  image: 4.5.4
  flutter_secure_storage: ^9.2.4
""").replace('    - family: BrainSans','    - family: Malayalam\n      fonts:\n        - asset: assets/Malayalam.ttf\n    - family: BrainSans').replace('    - assets/copyright','    - assets/Malayalam-OFL.txt\n    - assets/copyright'))
for x in ['desk','business_store','gym_demo','gym_seed']:
 p='lib/data/'+x+'.dart'
 s=get(p).replace("import 'dart:io';","").replace("import 'package:sqlite3/sqlite3.dart';","import 'webdb.dart';")
 if x=='desk':
  s=between(s,'String? demoDirectory;','typedef DeskRow',"""Database openSnapshot(Sector s,DateTime day,Database Function() seed,{bool persistent=false,String namespace=''}){
 final db=takeReady(s,day,namespace)??seed();
 try{restoreOperations(s,day,db,namespace);return db;}catch(_){db.dispose();rethrow;}
}
""")
  s=s.replace("db.execute(preview?'ROLLBACK':'COMMIT');","if(!preview)saveOperation(this,day,action,id,module,name,note,amount,due,extra,values);\n     db.execute(preview?'ROLLBACK':'COMMIT');")
 put(p,s)
p='lib/data/direct_gemini.dart'
s=get(p).replace("import 'dart:io';","import 'package:http/http.dart' as http;").replace("import 'package:flutter_secure_storage/flutter_secure_storage.dart';","")
s=between(s,'  static const slot','  Future<void> save',"""  String? token;
  Future<String?> read()async=>token;
  Future<void> remove()async{token=null;}
""").replace('await vault.write(key:slot,value:key);','token=key;')
s=between(s,'  final client=HttpClient','class DirectGemini',"""  try{
    final response=await http.post(endpoint,headers:{...headers,'Content-Type':'application/json'},body:utf8.encode(jsonEncode(body))).timeout(const Duration(seconds:75));
    if(response.statusCode!=200)throw Exception(geminiError(response.statusCode));
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }on TimeoutException{throw Exception('Gemini timed out. Please try again.');}
  on http.ClientException{throw Exception('Could not reach Gemini. Check your connection and browser permissions.');}
}

""")
put(p,s)
p='lib/data/gym_output.dart'
s=get(p).replace("import 'package:flutter_tts/flutter_tts.dart';","import 'browser.dart';")
s=between(s,' final _tts','Future<Attachment> gymPdf',""" Future<void> speakLocale(String text,String lang)async=>speakIn(text,lang);
 Future<void> speak(GymReport r)=>sayText(r.reply,r.request.malayalam);
 Future<void> sayText(String text,bool ml)async=>speakWeb(text,ml);
 Future<void> stop()async=>stopSpeaking();
}
""")
put(p,s)
p='lib/presentation/app.dart'
s=get(p).replace("import 'dart:async';","import 'dart:async';\nimport '../data/webdb.dart';")
s=between(s,"part 'entry.dart';",'final router')
s=s[:s.index('void openTask')]+get('tools/webdemo/shell.dart')
put(p,s)
p='lib/presentation/ui.dart'
s=get(p).split('Widget memoryRow')[0]
s=between(s,'Widget toggle(','Widget chip(')
s=between(s,'Widget nav(','Widget frame(',"Widget nav(int i)=>const SizedBox.shrink();\n")
put(p,s)
p='lib/presentation/business.dart'
s=get(p).replace("action('Open Second Brain',()=>go(8))","gap(12),small('Safari · Share > Add to Home Screen'),gap(16)")
s=s.replace("circle('KeyRound',()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()))","TextButton.icon(onPressed:()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()),icon:const Icon(Icons.key_rounded),label:const Text('Gemini key'))")
put(p,s)
p='lib/presentation/gym.dart'
s=get(p).replace("say('PDF saved')","say('PDF ready. Check your downloads.')").replace("if(r.request.pdf)export();","if(r.request.pdf)say('Tap Save PDF to download your report.');")
put(p,s)
for name,path in {'webdb.dart':'lib/data/webdb.dart','browser.dart':'lib/data/browser.dart','providers.dart':'lib/application/providers.dart','main.dart':'lib/main.dart','index.html':'web/index.html','manifest.json':'web/manifest.json','bridge.js':'web/bridge.js'}.items():put(path,(src/name).read_text())
