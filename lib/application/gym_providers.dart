import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/gym.dart';
import '../domain/models.dart';
import '../data/gym_ai.dart';
import '../data/gym_demo.dart';
import '../data/gym_output.dart';
import 'providers.dart';
import '../domain/business.dart';
import '../data/business_ai.dart';
import '../data/business_store.dart';
import '../data/desk.dart';
import '../data/review.dart';
import '../data/voice_ai.dart';
import '../domain/voice.dart';

final changeService=Provider.family<ChangeService,Sector>((ref,s)=>ChangeService(ref.watch(deskProvider(s))));
final voiceDecision=Provider<DecisionReader>((ref)=>GeminiDecision(ref.watch(geminiKeysProvider).read));
final deskProvider=Provider.family<Desk,Sector>((ref,s)=>ref.watch(sectorData(s)) as Desk);

final gymDataProvider=Provider<GymData>((ref){final db=DemoGym();ref.onDispose(db.close);return db;});
final gymInterpreterProvider=Provider<GymInterpreter>((ref)=>GeminiGym(ref.watch(geminiKeysProvider).read));
final gymPdfProvider=Provider<Future<Attachment> Function(GymReport)>((ref)=>gymPdf);
final gymSpeechProvider=Provider((ref)=>GymSpeaker());
final gymChatProvider=NotifierProvider.family<Conversation,List<GymReport>,Sector>(Conversation.new);
final sectorData=Provider.family<GymData,Sector>((ref,s){
 if(s==Sector.gym)return ref.watch(gymDataProvider);
 final db=BusinessStore(s);ref.onDispose(db.close);return db;
});
final sectorAI=Provider.family<GymInterpreter,Sector>((ref,s)=>s==Sector.gym?ref.watch(gymInterpreterProvider):BusinessPlanner(s,ref.watch(geminiKeysProvider).read));
final gymVoiceProvider=StateProvider.autoDispose<bool>((ref)=>true);

class Conversation extends FamilyNotifier<List<GymReport>,Sector>{
 @override List<GymReport> build(Sector arg)=>const [];
 void add(GymReport report)=>state=List.unmodifiable([report,...state.take(9)]);
 void clear()=>state=const [];
}

typedef DeskScope=(Sector,Measure?,String);
class DeskFilter extends AutoDisposeFamilyNotifier<String,DeskScope>{
 Timer? _timer;
 @override String build(DeskScope arg){
   ref.onDispose(()=>_timer?.cancel());
   return '';
 }
 void search(String value){
   _timer?.cancel();
   if(value.trim().isEmpty){replace('');return;}
   _timer=Timer(const Duration(milliseconds:165),()=>replace(value));
 }
 void replace(String value){_timer?.cancel();state=value.trim().toLowerCase();}
}
final deskFilter=NotifierProvider.autoDispose.family<DeskFilter,String,DeskScope>(DeskFilter.new);
final deskRecords=Provider.autoDispose.family<List<DeskRow>,DeskScope>((ref,k){
 final desk=ref.watch(deskProvider(k.$1));
 return desk.list(DateTime.parse(k.$3),module:k.$2);
});
final filteredRecords=Provider.autoDispose.family<List<DeskRow>,DeskScope>((ref,k){
 final records=ref.watch(deskRecords(k));
 final query=ref.watch(deskFilter(k));
 if(query.isEmpty)return records;
 final fields=k.$2!=null?const ['subject','note','stage']:k.$1==Sector.gym?const ['name','phone','trainer']:const ['item','client','person','status','ref'];
 final id=query.replaceFirst(RegExp(r'^#'),'');
 return records.where((r)=>r['id'].toString()==id||fields.map((f)=>r[f]).join(' ').toLowerCase().contains(query)).toList(growable:false);
});

bool isWriteCommand(String words)=>RegExp(r'\b(add|edit|update|change|restock|assign|renew|sell|collect|set|reassign|cancel|complete|mark|create|record|close|remove|delete)\b|മാറ്റൂ|മാറ്റുക|ചേർക്ക|കൂട്ടൂ|കുറയ്ക്ക|പുതുക്ക|ചെയ്യൂ',caseSensitive:false).hasMatch(words);
