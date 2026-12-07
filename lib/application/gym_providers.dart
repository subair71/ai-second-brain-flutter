import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/gym.dart';
import '../domain/models.dart';
import '../data/gym_ai.dart';
import '../data/gym_demo.dart';
import '../data/gym_output.dart';
import 'providers.dart';

final gymDataProvider=Provider<GymData>((ref){final db=DemoGym();ref.onDispose(db.close);return db;});
final gymInterpreterProvider=Provider<GymInterpreter>((ref)=>GeminiGym(ref.watch(geminiKeysProvider).read));
final gymPdfProvider=Provider<Future<Attachment> Function(GymReport)>((ref)=>gymPdf);
final gymSpeechProvider=Provider((ref)=>GymSpeaker());
final gymChatProvider=StateProvider.autoDispose<List<GymReport>>((ref)=>[]);
final gymVoiceProvider=StateProvider.autoDispose<bool>((ref)=>true);
