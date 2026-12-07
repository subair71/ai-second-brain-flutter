import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/data/business_store.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/data/desk.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/domain/business.dart';

void main(){
 final d=DateTime.utc(2026,12,8);
 test('Daily demo persists gym visits, fee settlement, pass and renewal',()async{
   final dir=Directory.systemTemp.createTempSync();
   demoDirectory=dir.path;
   final db=DemoGym();
   addTearDown((){db.close();demoDirectory=null;dir.deleteSync(recursive:true);});
   db.apply(d,'Add member',name:'Alex Demo',note:'000111111',extra:'Plus');
   db.apply(d,'Check in',id:501);
   db.close();
   expect(db.list(d,search:'#501').single['inside'],1);
   expect(()=>db.apply(d,'Check in',id:501),throwsException);
   db.apply(d,'Check out',id:501);
   db.apply(d,'Collect fees',id:501);
   db.apply(d,'Renew 30 days',id:501);
   expect(db.list(d,search:'Alex Demo').single['due'],0);
   expect(db.list(d,search:'Alex Demo').single['inside'],0);
   final q=localGym('Gym pass #501 PDF',null)!;
   expect(q.topic,GymTopic.pass);
   final pass=await gymPdf(db.report(q,d));
   Directory('build/screens').createSync(recursive:true);
   File('build/screens/gym-pass.pdf').writeAsBytesSync(pass.bytes);
   expect(pass.bytes.length,greaterThan(1000));
   expect(db.list(d.add(const Duration(days:1)),search:'#501'),isEmpty);
 });
 for(final s in Sector.values.where((s)=>s!=Sector.gym)){
   test('${s.title} workflows, mutations and report consistency',(){
     final db=BusinessStore(s);addTearDown(db.close);
     GymReport report(Measure m)=>db.report(WorkQuery(s,m,'demo',period:'today'),d);
     final rows=db.list(d);
     for(final m in s.registers){
       db.apply(d,'Add record',name:'Demo record',module:m,due:'2026-12-20',amount:10);
       final id=db.list(d,module:m,search:'Demo record').single['id'] as int;
       for(final next in m.stages.skip(1)){db.apply(d,next,module:m,id:id);}
       expect(report(m).rows.first.value,contains(m.stages.last));
     }
     switch(s){
       case Sector.trading:case Sector.grocery:
         final total=report(Measure.sales).amount!;
         db.apply(d,'Sell units',id:rows.first['id'],amount:1);
         expect(report(Measure.sales).amount,greaterThan(total));
         expect(()=>db.apply(d,'Sell units',id:rows.first['id'],amount:99999),throwsException);
         db.apply(d,'Restock',id:rows.first['id'],amount:1);
         expect(db.list(d).first['level'],rows.first['level']);
       case Sector.hotel:
         final room=rows.firstWhere((r)=>r['status']=='Available');
         db.apply(d,'Guest check-in',id:room['id'],name:'Demo',amount:500);
         expect(()=>db.apply(d,'Guest check-out',id:room['id']),throwsException);
         db.apply(d,'Collect balance',id:room['id']);
         db.apply(d,'Guest check-out',id:room['id']);
         expect(report(Measure.departures).rows.any((r)=>r.label.contains('Demo')),isTrue);
       case Sector.construction:
         final cost=report(Measure.cost).amount!;
         db.apply(d,'Update progress',id:rows.first['id'],amount:99);
         db.apply(d,'Add workers',id:rows.first['id'],amount:3);
         db.apply(d,'Material expense',id:rows.first['id'],amount:200);
         expect(report(Measure.cost).amount,cost+575);
         expect(report(Measure.progress).bars.first,99);
       case Sector.cleaning:case Sector.consultancy:
         final pending=rows.firstWhere((r)=>r['status']=='Scheduled');
         final total=report(Measure.sales).amount!;
         db.apply(d,s==Sector.cleaning?'Complete job':'Close case',id:pending['id'],amount:400);
         expect(report(Measure.sales).amount,total+400);
       default:fail('Unexpected business');
     }
     expect(()=>db.open(d).execute('DELETE FROM ledger'),throwsA(anything));
   });
 }
}
