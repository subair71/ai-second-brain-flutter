"""Prepare an isolated Flutter web target from the native business screens."""
import pathlib,shutil
root=pathlib.Path.cwd()
src=root/'tools/webdemo'
out=root/'web_target'
out.mkdir(exist_ok=True)
# Remove previously generated Dart sources when rebuilding an older web target.
shutil.rmtree(out/'lib',ignore_errors=True)
def get(p):return (root/p).read_text()
def put(p,s):
 f=out/p;f.parent.mkdir(parents=True,exist_ok=True);f.write_text(s)
def copy(p):put(p,get(p))
def between(s,a,b,new=''):return s[:s.index(a)]+new+s[s.index(b,s.index(a)):]
# This assembled package must be analyzed independently of the source templates.
put('analysis_options.yaml', 'analyzer: {}\n')
shutil.copytree('assets',out/'assets',dirs_exist_ok=True)
for f in (root/'lib/presentation').glob('member_*.dart'):copy(str(f.relative_to(root)))
for p in ['data/member_portal','domain/club','domain/gym_workspace','domain/models','domain/voice','domain/gym','domain/business','data/gym_connection','data/session_microphone','application/club_service','presentation/gym_app','presentation/gym_key','presentation/gym_widgets','presentation/gym_entry','presentation/club','presentation/voice_session']:
 copy('lib/'+p+'.dart')
put('pubspec.yaml',between(get('pubspec.yaml'),'  path_provider:','dev_dependencies:',"""  sqlite3: 2.7.5
  pdf: 3.11.3
  image: 4.5.4
  flutter_secure_storage: ^9.2.4
"""))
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
put('lib/application/gym_providers.dart', "import 'package:flutter_riverpod/flutter_riverpod.dart';\nimport '../data/gym_output.dart';\nfinal gymSpeechProvider=Provider((ref)=>GymSpeaker());\n")
copy('lib/main.dart')
for name,path in {'browser.dart':'lib/data/browser.dart','providers.dart':'lib/application/providers.dart','index.html':'web/index.html','manifest.json':'web/manifest.json','bridge.js':'web/bridge.js'}.items():put(path,(src/name).read_text())

put('lib/data/member_reminders.dart', "import 'member_portal.dart';\nFuture<void> reminderPreference(MemberPortal m,String preference,bool on)async{}\nFuture<void> scheduleClassReminder(MemberPortal m,String slot,String label)async{}\nFuture<void> cancelClassReminder(MemberPortal m,String slot)async{}\n")
