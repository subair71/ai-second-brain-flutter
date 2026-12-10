import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/desk.dart';
import '../domain/business.dart';
import '../domain/gym.dart';
import 'gym_providers.dart' show deskProvider;

typedef DeskScope=({Sector sector,Measure? module,String day,String register});

final deskRecords=Provider.autoDispose.family<List<DeskRow>,DeskScope>((ref,scope){
  final desk=ref.watch(deskProvider(scope.sector));
  ref.onDispose(desk.onChange(ref.invalidateSelf));
  final day=DateTime.parse(scope.day);
  if(scope.sector==Sector.gym&&scope.register!='members'){
    return desk.listGymItems(day,scope.register);
  }
  return desk.list(day,module:scope.module);
});

List<DeskRow> filterDeskRecords(DeskScope scope,List<DeskRow> rows,String search,{GymTopic? queue}){
  final query=search.trim().toLowerCase();
  if(query.isEmpty&&queue==null)return rows;
  final fields=scope.module!=null?const ['subject','note','stage']:scope.sector!=Sector.gym?
    const ['item','client','person','status','ref']:switch(scope.register){
      'members'=>const ['name','phone','trainer'],
      'sessions'=>const ['member_name','trainer','slot','status'],
      'expenses'=>const ['name'],
      _=>const ['name','details'],
    };
  final id=query.replaceFirst(RegExp(r'^#'),'');
  final end=queue==GymTopic.expiring?dayKey(dateOnly(DateTime.parse(scope.day)).add(const Duration(days:7))):'';
  return rows.where((row){
    if(queue!=null&&!matchesMemberQueue(row,queue,scope.day,end))return false;
    if(query.isEmpty)return true;
    final idField=scope.register=='sessions'?'member_id':'id';
    return row[idField]?.toString()==id||
      fields.map((f)=>row[f]).join(' ').toLowerCase().contains(query);
  }).toList(growable:false);
}

bool isWriteCommand(String words)=>RegExp(
  r'\b(add|edit|update|change|restock|assign|renew|sell|collect|set|reassign|cancel|complete|mark|create|record|close|remove|delete)\b|^\s*(?:please\s+)?check[ -]?(in|out)\b|മാറ്റൂ|മാറ്റുക|ചേർക്ക|കൂട്ടൂ|കുറയ്ക്ക|പുതുക്ക|ചെയ്യൂ',
  caseSensitive:false).hasMatch(words);
