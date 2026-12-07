import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/data/business_store.dart';
import 'package:second_brain/data/business_ai.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/models.dart';

void main(){
 final day=DateTime.utc(2026,12,8);
 for(final s in [Sector.trading,Sector.cleaning,Sector.construction]){
   test('${s.title}: rolling year, invoice reconciliation, read isolation and PDF',()async{
     final db=BusinessStore(s);addTearDown(db.close);
     GymReport report(Measure m,{String group='day',String filter=''})=>db.report(WorkQuery(s,m,'demo',period:'year',group:group,filter:filter),day);
     for(final m in s.reports){expect(db.report(WorkQuery(s,m,m.name),day).business,s.title);}
     final sales=report(Measure.sales);
     expect(sales.rows.length,365);
     expect(sales.amount,report(Measure.paid).amount!+report(Measure.dues).amount!);
     expect(sales.amount,report(Measure.profit).amount!+report(Measure.cost).amount!);
     expect(report(Measure.sales,filter:"x' OR 1=1 --").rows,isEmpty);
     expect(()=>db.report(WorkQuery(Sector.gym,Measure.cost,'x'),day),throwsException);
     final breakdown=report(Measure.sales,group:'month');
     expect(breakdown.amount,sales.amount);
     final pdf=await gymPdf(breakdown);
     Directory('build/screens').createSync(recursive:true);
     File('build/screens/gym-${s.name}.pdf').writeAsBytesSync(pdf.bytes);
     expect(String.fromCharCodes(pdf.bytes.take(4)),'%PDF');
     if(s==Sector.trading)expect(report(Measure.stock).rows.length,12);
     if(s==Sector.cleaning)expect(report(Measure.staff).bars.reduce((a,b)=>a+b)+report(Measure.absent).bars.reduce((a,b)=>a+b),365*12);
     if(s==Sector.construction){
       expect(report(Measure.progress).rows.length,6);
       expect(report(Measure.cost).amount,report(Measure.materials).amount!+report(Measure.labour).amount!);
     }
   });
   test('${s.title} Gemini audio to ranked SQL and PDF followup',()async{
     var repeat=false;
     final api=BusinessPlanner(s,()async=>'mock',send:(url,headers,body)async{
       expect(body['contents'][0]['parts'][0]['inlineData']['mimeType'],'audio/wav');
       return {'candidates':[{'content':{'parts':[{'functionCall':{'name':'queryBusiness','args':{'measure':repeat?'repeat':'sales','period':'lastMonth','group':'client','limit':3,'order':'desc','ml':true,'pdf':repeat,'transcript':'കഴിഞ്ഞ മാസം'}}}]}}]};
     });
     final audio=Attachment('q','audio/wav',Uint8List(24));
     final q=await api.understand('',audio,null);
     final db=BusinessStore(s);addTearDown(db.close);
     final r=db.report(q,day);
     expect(r.rows.length,3);expect(r.bars.first,greaterThanOrEqualTo(r.bars.last));
     repeat=true;
     final next=await api.understand('',audio,q);
     expect(next.pdf,isTrue);expect(next.context,q.context);
   });
 }
}
