import '../domain/gym.dart';

class DemoGym implements GymData{
 const DemoGym();
 @override GymReport report(GymRequest request,DateTime day){
   final date=day.toIso8601String().substring(0,10);
   const visits=[
    ('Asha Nair','06:05','07:10'),('Ravi Kumar','06:18','07:25'),
    ('Neha Roy','06:35','07:35'),('Adil Ali','08:10','09:00'),
    ('Sara James','17:15','18:10'),('Nikhil Das','18:20','19:30'),
    ('Hiba Noor','19:40',''),('Vivek Raj','19:50',''),('Diya Jose','20:05',''),
   ];
   const absent=['Manu Dev','Lina Paul','Nila S'];
   const payments={'Diya Jose':1500,'Adil Ali':1500,'Lina Paul':2400};
   const dues={'Manu Dev':600,'Nila S':900};
   final buckets=<String,int>{};
   for(final v in visits){
     final h=v.$2.substring(0,2);
     buckets[h]=(buckets[h]??0)+1;
   }
   final hours=buckets.keys.toList()..sort((a,b)=>buckets[b]!.compareTo(buckets[a]!));
   GymRow row(String a,String b)=>(label:a,value:b);
   final t=request.topic;
   final List<GymRow> rows=switch(t){
    GymTopic.arrivals=>[for(final v in visits)row(v.$1,v.$2)],
    GymTopic.departures=>[for(final v in visits)if(v.$3.isNotEmpty)row(v.$1,v.$3)],
    GymTopic.inside=>[for(final v in visits)if(v.$3.isEmpty)row(v.$1,'Since ${v.$2}')],
    GymTopic.attendance=>[for(final v in visits)row(v.$1,'${v.$2} - ${v.$3.isEmpty?"Inside":v.$3}')],
    GymTopic.absent=>[for(final n in absent)row(n,'No visit')],
    GymTopic.active=>[for(final n in [...visits.map((v)=>v.$1),...absent])row(n,'Active')],
    GymTopic.joins=>[row('Diya Jose','Monthly')],
    GymTopic.expired=>[row('Tara V','2 days ago'),row('Anil Rao','5 days ago')],
    GymTopic.expiring=>[row('Manu Dev','In 2 days'),row('Nila S','In 6 days')],
    GymTopic.renewals=>[row('Adil Ali','Monthly'),row('Lina Paul','2 months')],
    GymTopic.dues=>[for(final e in dues.entries)row(e.key,'INR ${e.value}')],
    GymTopic.payments=>[for(final e in payments.entries)row(e.key,'INR ${e.value}')],
    GymTopic.trainers=>[row('Maya','06:00 - 14:00'),row('Arjun','14:00 - 22:00')],
    GymTopic.sessions=>[row('Asha / Maya','06:10'),row('Nikhil / Arjun','18:30')],
    GymTopic.classes=>[row('Yoga / Maya','07:00'),row('Strength / Arjun','17:30'),row('Mobility / Arjun','20:15')],
    GymTopic.trials=>[row('Joel John','Walk-in'),row('Reema Ali','Referral')],
    GymTopic.leads=>[row('Joel John','Follow up'),row('Reema Ali','Trial complete'),row('Mary Roy','Call back')],
    GymTopic.peak=>[for(final h in hours)row('$h:00 - $h:59','${buckets[h]} visits')],
   };
   final amounts=t==GymTopic.dues?dues:t==GymTopic.payments?payments:null;
   return GymReport(request,date,rows,amounts?.values.fold<int>(0,(a,b)=>a+b));
 }
}
