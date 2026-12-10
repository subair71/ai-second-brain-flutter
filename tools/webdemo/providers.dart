import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/direct_gemini.dart';
import '../data/browser.dart';
import '../domain/models.dart';
final workspaceProvider=Provider((_)=>const Workspace());
final geminiKeysProvider=Provider((_)=>GeminiKeys());
final jobProvider=StateProvider((_)=>false);
final deviceProvider=Provider((_)=>BrowserDevice());
