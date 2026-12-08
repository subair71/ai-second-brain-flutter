import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/domain/voice.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/data/business_ai.dart';
import 'package:second_brain/data/business_store.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/data/gym_ai.dart';
import 'package:second_brain/data/desk.dart';
import 'package:second_brain/data/review.dart';
import 'package:second_brain/data/voice_ai.dart';

void main(){
 final d=DateTime.utc(2026,12,8,12);
 final wav=Attachment('audio','audio/wav',Uint8List(24));
 test('Only explicit, single spoken confirmation can authorize a pending change',()async{
   for(final raw in ['Confirm.','സ്ഥിരീകരിക്കുക','cancel','വേണ്ട','no don’t confirm','yes','confirm and sell two','', 'maybe']){
     final reader=GeminiDecision(()async=>'mock',send:(url,h,b)async=>{'candidates':[{'finishReason':'STOP','content':{'parts':[{'text':raw}]}}]});
     final result=await reader.read(wav);
     expect(result,['Confirm.','സ്ഥിരീകരിക്കുക'].contains(raw)?Decision.confirm:['cancel','വേണ്ട'].contains(raw)?Decision.cancel:Decision.unclear);
   }
 });
 for(final s in Sector.values){
   test('${s.title} voice proposal, validation, cancel and commit',()async{
     final Desk desk=s==Sector.gym?DemoGym():BusinessStore(s);
     addTearDown(()=>desk.open(d).dispose());
     final service=ChangeService(desk);
     Review make(String action,Json args)=>service.prepare(VoiceChange(s,action,action,args),d);
     void commit(String action,Json args)=>make(action,args).confirm(d);
     final String action=s==Sector.gym?'Add member':'Add record';
     final args=<String,dynamic>{'action':action,'transcript':'add example','ml':false,'name':'Voice Test',if(s==Sector.gym)'phone':'00088222' else 'register':s.registers.first.name};
     Future<Json> send(Uri url,Map<String,String> headers,Json body)async{
       expect(body['contents'][0]['parts'][0]['inlineData']['mimeType'],'audio/wav');
       expect(body['toolConfig']['functionCallingConfig']['allowedFunctionNames'],contains('prepareChange'));
       return {'candidates':[{'content':{'parts':[{'functionCall':{'name':'prepareChange','args':args}}]}}]};
     }
     final GymInterpreter api=s==Sector.gym?GeminiGym(()async=>'mock',send:send):BusinessPlanner(s,()async=>'mock',send:send);
     final req=await api.understand('',wav,null) as VoiceChange;
     List<DeskRow> find()=>desk.list(d,module:s.registers.firstOrNull,search:'Voice Test');
     final cancelled=service.prepare(req,d);
     expect(find(),isEmpty);cancelled.cancel();expect(()=>cancelled.confirm(d),throwsException);
     final expired=service.prepare(req,d);expect(()=>expired.confirm(d.add(const Duration(minutes:6))),throwsException);
     expect(find(),isEmpty);
     final ready=service.prepare(req,d);ready.confirm(d);
     expect(find(),hasLength(1));expect(()=>ready.confirm(d),throwsException);
     expect(()=>make('Delete',{}),throwsException);
     for(final m in s.registers){
       commit('Add record',{'register':m.name,'name':'Demo subject','amount':22});
       final r=desk.list(d,module:m,search:'Demo subject').single;
       final fields={'register':m.name,'target':'#${r["id"]}'};
       final stale=make('Edit record',{...fields,'amount':70});
       commit('Edit record',{...fields,'amount':39,'note':'edited'});
       expect(()=>stale.confirm(d),throwsException);
       commit('Advance record',fields);
       final updated=desk.list(d,module:m,search:'Demo subject').single;
       expect(updated['amount'],39);expect(updated['stage'],m.stages[1]);
     }
     switch(s){
       case Sector.gym:
         commit('Edit profile',{'target':'501','person':'Noor'});
         commit('Check in',{'target':'501'});
         expect(desk.list(d,search:'#501').single['inside'],1);
         commit('Check out',{'target':'501'});
         commit('Collect fees',{'target':'501'});
         commit('Change plan',{'target':'501','plan':'Plus'});
         commit('Renew 30 days',{'target':'501'});
         expect(desk.list(d,search:'#501').single['due'],0);
         commit('Add event',{'category':'classes','name':'Stretch','note':'10:00'});
         commit('Edit event',{'category':'classes','target':'Stretch','note':'11:00'});
         commit('Add expense',{'name':'VoiceExpense','amount':72});
         commit('Edit expense',{'target':'VoiceExpense','amount':96});
       case Sector.grocery:case Sector.trading:
         commit('Add product',{'item':'Beans','quantity':8,'cost':6,'price':9,if(s==Sector.grocery)'days':3});
         commit('Change price',{'target':'Beans','price':11});
         commit('Restock',{'target':'Beans','quantity':2});
         commit('Sell units',{'target':'Beans','quantity':4});
         expect(desk.list(d,search:'Beans').single['revenue'],44);
         commit('Set stock',{'target':'Beans','quantity':2});
         expect(()=>make('Sell units',{'target':'Beans','quantity':3}),throwsException);
       case Sector.construction:
         commit('Add site',{'item':'Sky Point','client':'Demo'});
         commit('Update progress',{'target':'Sky Point','quantity':80});
         commit('Add workers',{'target':'Sky Point','quantity':4});
         commit('Material expense',{'target':'Sky Point','amount':440});
         expect(desk.list(d,search:'Sky Point').single['cost'],940);
         expect(()=>make('Update progress',{'target':'Sky Point','quantity':120}),throwsException);
       case Sector.hotel:
         commit('Add room',{'item':'Room 900'});
         commit('Guest check-in',{'target':'900','name':'John','amount':280});
         commit('Collect balance',{'target':'Room 900'});
         commit('Guest check-out',{'target':'Room 900'});
         commit('Room ready',{'target':'Room 900'});
         expect(desk.list(d,search:'Room 900').single['status'],'Available');
       case Sector.consultancy:case Sector.cleaning:
         final cleaning=s==Sector.cleaning;
         commit(cleaning?'Add job':'Add case',{'item':'New service','client':'Team Z','person':'Maya'});
         commit('Edit details',{'target':'Team Z','client':'Team Q'});
         commit('Reassign',{'target':'Team Q','person':'Adil'});
         if(cleaning){
           commit('Cancel job',{'target':'Team Q'});
           commit('Assign job',{'target':'Team Q','client':'Team Q','item':'New service','person':'Sara'});
         }else{commit('Set hours',{'target':'Team Q','quantity':3});}
         commit(cleaning?'Complete job':'Close case',{'target':'Team Q','amount':320});
         expect(desk.list(d,search:'Team Q').single['revenue'],320);
     }
   });
 }
}
