export 'desk_filters.dart';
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

final gymBranchProvider=StateProvider<GymBranch>((ref)=>GymBranch.dubaiMarina);
final _branchDatabase=Provider.family<GymData,GymBranch>((ref,branch){
  final db=DemoGym(branch:branch);
  ref.onDispose(db.close);
  return db;
});
final gymDataProvider=Provider<GymData>((ref)=>ref.watch(_branchDatabase(ref.watch(gymBranchProvider))));
final gymInterpreterProvider=Provider<GymInterpreter>((ref)=>GeminiGym(ref.watch(geminiKeysProvider).read));
final gymPdfProvider=Provider<Future<Attachment> Function(GymReport)>((ref)=>gymPdf);
final gymSpeechProvider=Provider((ref)=>GymSpeaker());
final branchChatProvider=StateProvider.family<List<GymReport>,(Sector,GymBranch?)>((ref,scope)=>[]);
final sectorData=Provider.family<GymData,Sector>((ref,s){
 if(s==Sector.gym)return ref.watch(gymDataProvider);
 final db=BusinessStore(s);ref.onDispose(db.close);return db;
});
final sectorAI=Provider.family<GymInterpreter,Sector>((ref,s)=>s==Sector.gym?ref.watch(gymInterpreterProvider):BusinessPlanner(s,ref.watch(geminiKeysProvider).read));
final gymVoiceProvider=StateProvider.autoDispose<bool>((ref)=>true);
