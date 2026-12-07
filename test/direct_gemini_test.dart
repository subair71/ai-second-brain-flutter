import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:second_brain/data/direct_gemini.dart';
import 'package:second_brain/domain/models.dart';
Json reply(Json data)=>{'candidates':[{'content':{'parts':[{'thought':true,'text':'ignore'},{'text':jsonEncode(data)}]}}]};
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const fake='test-only-credential-0000';
  final keys=GeminiKeys(const FlutterSecureStorage());
  setUp(()=>FlutterSecureStorage.setMockInitialValues({}));
  test('No key means no network request',()async{
    final api=DirectGemini(keys.read,send:(_,__,___)async=>fail('unexpected request'));
    await expectLater(api.request({'kind':'text'}),throwsA(predicate((e)=>e.toString().contains('Settings'))));
  });
  test('Synthetic test, replace failure and removal',()async{
    await keys.save(' $fake ',send:(uri,headers,body)async{
      expect(uri.host,'generativelanguage.googleapis.com');
      expect(uri.query,isEmpty);
      expect(headers['x-goog-api-key'],fake);
      expect(jsonEncode(body),isNot(contains(fake)));
      expect(jsonDecode(body['contents'][0]['parts'][0]['text'])['memories'],isEmpty);
      return reply({'answer':'OK','sources':[]});
    });
    expect(await keys.read(),fake);
    await expectLater(keys.save('replacement-key-000000',send:(_,__,___)async=>throw Exception('Access denied')),throwsException);
    expect(await keys.read(),fake);
    await keys.remove();
    expect(await keys.read(),isNull);
  });
  test('Only matching sources survive',()async{
    final api=DirectGemini(()async=>fake,send:(_,__,___)async=>reply({'answer':'ശരി','sources':['a','b','a']}));
    final result=await api.request({'kind':'chat','notes':[{'id':'a'}],'question':'when?'});
    expect(result['sources'],['a']);
    expect(result['answer'],'ശരി');
  });
  for(final mime in ['audio/wav','image/png','application/pdf','text']){
    test('Structured memory from $mime',()async{
      final api=DirectGemini(()async=>fake,send:(_,__,body)async{
        final parts=body['contents'][0]['parts'] as List;
        if(mime=='text'){expect(parts.single['text'],contains('milk'));}
        else{expect(parts.first['inlineData'],{'mimeType':mime,'data':'YQ=='});}
        return reply({'title':'title','body':'body','collection':'Home','due':'invalid','translation':''});
      });
      final result=await api.request(mime=='text'?{'kind':'text','question':'milk'}:{'kind':'extract','mime':mime,'data':'YQ=='});
      expect(result['due'],'');
    });
  }
  test('Reject blocked or malformed replies',()async{
    final api=DirectGemini(()async=>fake,send:(_,__,___)async=>{'candidates':[]});
    await expectLater(api.request({'kind':'text','question':'hi'}),throwsException);
  });
}
