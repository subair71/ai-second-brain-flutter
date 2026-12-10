import 'dart:js_interop';
import 'dart:convert';
import 'session_microphone.dart';
import '../domain/models.dart';
@JS('bilvok.start') external JSPromise<JSString> _begin();
@JS('bilvok.end') external JSPromise<JSString> _end();
@JS('bilvok.cancel') external void _cancel();
@JS('bilvok.speak') external JSPromise<JSAny?> _speak(JSString words,JSString lang);
@JS('bilvok.stopSpeaking') external void stopSpeaking();
@JS('bilvok.download') external void _download(JSUint8Array bytes,JSString filename);
@JS('bilvok.level') external double _level();
Future<void> speakIn(String text,String lang)async{await _speak(text.toJS,lang.toJS).toDart;}
Future<void> speakWeb(String text,bool ml)=>speakIn(text,ml?'ml-IN':'en-IN');
class BrowserDevice implements MicrophoneInput{
 late final sessionMic=SessionMicrophone(this);
 Stream<double> get levels=>Stream.periodic(const Duration(milliseconds:120),(_)=>_level());
 @override Future<void> discard()=>cancel();
 BrowserDevice get recorder=>this;
 Future<void> cancel()async=>_cancel();
 Future<void> start()async{
   final error=(await _begin().toDart).toDart;
   if(error.isNotEmpty)throw Exception(error);
 }
 Future<Attachment> stop()async{
   final data=(await _end().toDart).toDart;
   if(data.isEmpty)throw Exception('No recording. Allow the microphone in Safari, then try again.');
   return Attachment('Voice','audio/wav',base64Decode(data));
 }
 Future<bool> saveFile(Attachment file)async{_download(file.bytes.toJS,file.name.toJS);return true;}
}
