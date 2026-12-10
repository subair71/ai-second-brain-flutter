import 'dart:convert';
import 'dart:js_interop';
import 'package:sqlite3/wasm.dart';
import 'package:sqlite3/common.dart';
import '../domain/business.dart';
import '../domain/gym.dart';
import 'desk.dart';
import 'business_store.dart';
import 'gym_seed.dart';
import 'gym_demo.dart';
export 'package:sqlite3/common.dart' show ResultSet;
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
String namespaceOf(Desk desk)=>desk is DemoGym && desk.branch!=GymBranch.dubaiMarina?desk.branch.name:'';
String key(Sector s,String namespace)=>'bilvok-demo-08-${s.name}${namespace.isEmpty?'':'-$namespace'}';
List operations(Sector s,DateTime d,String namespace){
 final raw=getSaved(key(s,namespace).toJS).toDart;
 if(raw.isEmpty)return [];
 final a=jsonDecode(raw);
 return a['day']==dayKey(d)?a['items']:[];
}
void restoreOperations(Sector s,DateTime d,Database db,String namespace){
 restoring=true;
 try{
  final r=Replay(db,s);
  for(final entry in operations(s,d,namespace)){
   final m=entry[2]==null?null:s.registers.singleWhere((m)=>m.name==entry[2]);
   final stamp=entry.length>9?DateTime.parse(entry[9] as String):DateTime(d.year,d.month,d.day,20,30);
   r.apply(stamp,entry[0],id:entry[1],module:m,name:entry[3],note:entry[4],amount:entry[5],due:entry[6],extra:entry[7],values:entry[8]);
  }
 }catch(_){throw Exception('Could not restore saved changes. Stored records were preserved.');}finally{restoring=false;}
}
void saveOperation(Desk desk,DateTime d,String cmd,int id,Measure? module,String name,String note,int amount,String due,String extra,Map<String,dynamic> values){
 if(restoring)return;
 final s=desk.sector,namespace=namespaceOf(desk);
 try{
   final ops=operations(s,d,namespace)..add([cmd,id,module?.name,name,note,amount,due,extra,values,d.toIso8601String()]);
   save(key(s,namespace).toJS,jsonEncode({'day':dayKey(d),'items':ops}).toJS);
 }catch(_){throw Exception('Browser storage unavailable. The change was not saved.');}
}

// Keep the synchronous Desk contract. Build only the selected sector, in
// bounded slices, before handing the connection to its Riverpod repository.
final _prepared=<(Sector,String,String),Database>{};
Database? takeReady(Sector s,DateTime day,String namespace)=>_prepared.remove((s,dayKey(day),namespace));
final _ready=Expando<String>();
Future<void> prepareSector(Desk desk,DateTime date,bool Function() active)async{
 if(_ready[desk]==dayKey(date)||!active())return;
 final s=desk.sector;
 final db=sqlite3.openInMemory();
 final k=(s,dayKey(date),namespaceOf(desk));
 var installed=false;
 try{
   final slice=Stopwatch()..start();
   final steps=desk is DemoGym?seedGymSteps(db,date,branch:desk.branch):seedLedgerSteps(db,s,date);
   for(final _ in steps){
     if(slice.elapsedMilliseconds>=6){
       await Future<void>.delayed(const Duration(milliseconds:1));
       if(!active())return;
       slice.reset();
     }
   }
   _prepared[k]=db;installed=true;
   desk.open(date);
   _ready[desk]=dayKey(date);
 }finally{
   if(!installed){db.dispose();}
   else if(identical(_prepared[k],db)){_prepared.remove(k);db.dispose();}
 }
}
