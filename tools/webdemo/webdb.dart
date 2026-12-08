import 'dart:convert';
import 'dart:js_interop';
import 'package:sqlite3/wasm.dart';
import 'package:sqlite3/common.dart';
import '../domain/business.dart';
import '../domain/gym.dart';
import 'desk.dart';
typedef Database=CommonDatabase;
late WasmSqlite3 sqlite3;
Future<void> loadDb()async{
 sqlite3=await WasmSqlite3.loadFromUrl(Uri.base.resolve('sqlite3.wasm'));
 sqlite3.registerVirtualFileSystem(InMemoryFileSystem(),makeDefault:true);
}
@JS('bilvok.read') external JSString getSaved(JSString key);
@JS('bilvok.save') external void save(JSString key,JSString value);
class Replay with Desk{
 final Database db;
 @override final Sector sector;
 Replay(this.db,this.sector);
 @override Database open(DateTime day)=>db;
}
bool restoring=false;
String key(Sector s)=>'bilvok-demo-08-${s.name}';
List operations(Sector s,DateTime d){
 final raw=getSaved(key(s).toJS).toDart;
 if(raw.isEmpty)return [];
 final a=jsonDecode(raw);
 return a['day']==dayKey(d)?a['items']:[];
}
void restoreOperations(Sector s,DateTime d,Database db){
 restoring=true;
 try{
  final r=Replay(db,s);
  for(final entry in operations(s,d)){
   final m=entry[2]==null?null:s.registers.singleWhere((m)=>m.name==entry[2]);
   r.apply(d,entry[0],id:entry[1],module:m,name:entry[3],note:entry[4],amount:entry[5],due:entry[6],extra:entry[7],values:entry[8]);
  }
 }catch(_){save(key(s).toJS,''.toJS);}finally{restoring=false;}
}
void saveOperation(Sector s,DateTime d,String cmd,int id,Measure? module,String name,String note,int amount,String due,String extra,Map<String,dynamic> values){
 if(restoring)return;
 try{
   final ops=operations(s,d)..add([cmd,id,module?.name,name,note,amount,due,extra,values]);
   save(key(s).toJS,jsonEncode({'day':dayKey(d),'items':ops}).toJS);
 }catch(_){}
}
