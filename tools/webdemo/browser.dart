import 'dart:js_interop';
import 'dart:convert';
import '../domain/models.dart';
@JS('bilvok.start') external JSPromise<JSString> _begin();
@JS('bilvok.end') external JSPromise<JSString> _end();
@JS('bilvok.cancel') external void _cancel();
@JS('bilvok.speak') external void _speak(JSString words,JSString lang);
@JS('bilvok.stopSpeaking') external void stopSpeaking();
@JS('bilvok.download') external void _download(JSUint8Array bytes,JSString filename);
void speakIn(String text,String lang)=>_speak(text.toJS,lang.toJS);
void speakWeb(String text,bool ml)=>_speak(text.toJS,(ml?'ml-IN':'en-IN').toJS);
class BrowserDevice{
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
