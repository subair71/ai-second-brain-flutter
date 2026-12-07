import 'package:sqlite3/sqlite3.dart';
import '../domain/business.dart';
import '../domain/gym.dart';

const clients=['Atlas Foods','Palm Retail','Oasis Mart','Sky Hotel','Cedar Homes','Al Noor','Pearl Office','Falcon LLC','Nova Suites','Metro Cafe','Bay Group','Sand Tower'];
const products=['Safety boots','Gloves','Toolbox','Cable reel','Paint','LED panel','Drill','Tiles','Hose','Valve','Tape','Pump'];
const cleaners=['Sara','Amina','Ravi','Nadia','Mary','Amal','Lina','Adil','Maya','Noor','Sam','Asha'];
const services=['Deep clean','Office','Move out','Villa'];
const sites=['Marina Tower','Creek Villas','Jumeirah Mall','Palm Offices','Deira Plaza','Bay Residences'];

Database _seed(Sector s,DateTime day){
 final db=sqlite3.openInMemory();
 db.execute('BEGIN; CREATE TABLE ledger(dt TEXT,client TEXT,item TEXT,person TEXT,status TEXT,qty INTEGER,revenue INTEGER,paid INTEGER,cost INTEGER,materials INTEGER,labour INTEGER,level INTEGER,ref TEXT);');
 final insert=db.prepare('INSERT INTO ledger VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)');
 try{
 final first=historyStart(day),last=dateOnly(day);
 for(var d=first;!d.isAfter(last);d=d.add(const Duration(days:1))){
   final dt=dayKey(d),n=d.difference(first).inDays,age=last.difference(d).inDays;
   for(int i=0;i<(s==Sector.construction?6:12);i++){
     final k=n*137+i*83+n*i*13;
     final client=clients[(n+i*5)%12];
     final id='${s.name[0].toUpperCase()}${10001+n*12+i}';
     int paid(int sale)=>age<48&&k%5==0?sale~/2:sale;
     if(s==Sector.trading){
       final units=1+k%16,sale=units*(15+i*11),onHand=4+(i*17+age*3)%90;
       insert.execute([dt,client,products[i],'','Sold',units,sale,paid(sale),units*(9+i*7),0,0,onHand,id]);
     }else if(s==Sector.cleaning){
       final off=(i+n)%11==0;
       final status=off?'Absent':(i+2*n)%9==0?'Cancelled':age==0&&i%3==1?'Scheduled':'Completed';
       final job=(n+i)%4;
       final sale=status=='Completed'?180+job*65:0;
       insert.execute([dt,off?'':client,off?'':services[job],cleaners[i],status,1,sale,paid(sale),off?0:95+job*21,0,0,0,id]);
     }else{
       final labour=(12+k%24)*125,material=800+k%3600;
       final sale=5400+k%4100;
       insert.execute([dt,clients[i],sites[i],'','Active',labour~/125,sale,paid(sale),labour+material,material,labour,4+i*5+(n*(90-7*i)~/365),id]);
     }
   }
 }
 db.execute('CREATE INDEX byDate ON ledger(dt); COMMIT; PRAGMA query_only=ON;');
 }finally{insert.dispose();}
 return db;
}

class BusinessStore implements GymData {
 final Sector sector;
 BusinessStore(this.sector);
 Database? _db;
 String _date='';
 void close(){_db?.dispose();_db=null;}
 @override GymReport report(GymRequest request,DateTime day){
   if(request is! WorkQuery||request.sector!=sector||sector==Sector.gym||!sector.reports.contains(request.measure))throw Exception('Select a report from this business.');
   final q=request,m=q.measure;
   final (from,to)=datesFor(q,day);
   final hi=dayKey(to),lo=m.snapshot?hi:dayKey(from);
   final date=lo==hi?hi:'$lo - $hi';
   if(_db==null||_date!=dayKey(day)){close();_db=_seed(sector,day);_date=dayKey(day);}
   final args=<Object?>[lo,hi];
   final where=<String>['dt BETWEEN ? AND ?'];
   if(q.filter.isNotEmpty){
     where.add("(?=lower(client) OR ?=lower(item) OR ?=lower(person) OR ?=lower(ref))");
     args.addAll(List.filled(4,q.filter.trim().toLowerCase()));
   }
   final condition=switch(m){
     Measure.low=>'level<20',Measure.bookings=>"status!='Absent'",Measure.completed=>"status='Completed'",Measure.pending=>"status='Scheduled'",Measure.cancelled=>"status='Cancelled'",Measure.absent=>"status='Absent'",Measure.staff=>"status!='Absent'",Measure.dues=>'revenue>paid',Measure.paid||Measure.sales=>'revenue>0',_=>'1=1'
   };
   where.add(condition);
   final value=switch(m){
     Measure.progress||Measure.stock||Measure.low=>'level',Measure.units||Measure.workers=>'qty',Measure.sales=>'revenue',Measure.dues=>'revenue-paid',Measure.paid=>'paid',Measure.cost=>'cost',Measure.profit=>'revenue-cost',Measure.materials=>'materials',Measure.labour=>'labour',_=>'1'
   };
   final permitted=['none','day','month','client','item',if(sector==Sector.cleaning)'person'];
   if(!permitted.contains(q.group)||q.limit<0||q.limit>500||!['default','asc','desc'].contains(q.order))throw Exception('Unsupported grouping or ranking.');
   final g=m.snapshot?'item':q.group!='none'?q.group:q.chart||q.period=='compare'?(to.difference(from).inDays>31||q.period=='compare'?'month':'day'):'none';
   final grouped=g!='none';
   final key=switch(g){
     'month'=>'substr(dt,1,7)','day'=>'dt','client'=>'client','item'=>'item','person'=>'person',
     _=>switch(sector){
       Sector.cleaning=>"dt||' '||person||' '||status||' '||client||' '||item",
       Sector.construction=>"dt||' '||item",_=>"ref||' '||dt||' '||client||' '||item"
     }
   };
   final order=q.order=='asc'?'v ASC,k':q.order=='desc'?'v DESC,k':grouped?'k':'dt DESC,ref';
   final data=_db!.select("SELECT $key AS k,${grouped?'sum($value)':value} AS v FROM ledger WHERE ${where.join(' AND ')} ${grouped?'GROUP BY k':''} ORDER BY $order ${q.limit>0?'LIMIT ${q.limit}':''}",args);
   final numbers=[for(final row in data)row['v'] as int];
   final sum=numbers.fold<int>(0,(a,b)=>a+b);
   final mean=m==Measure.progress;
   String format(int v)=>m.money?'AED $v':mean?'$v%':'$v';
   final metric=numbers.isEmpty?'0':mean?format((sum/numbers.length).round()):m==Measure.low?'${numbers.length}':format(sum);
   final rows=<GymRow>[for(final row in data)(label:row['k'].toString().trim(),value:format(row['v'] as int))];
   final cap=mean?'Average completion':m==Measure.low?'Products below 20 units':m==Measure.workers&&lo!=hi?'Worker-days':(m==Measure.staff||m==Measure.absent)&&lo!=hi?'Staff-days':m==Measure.dues?'Unpaid on invoices in range':m.title;
   final first=rows.isNotEmpty&&(!grouped||q.order!='default'||rows.length==1)?' ${rows.first.label} · ${rows.first.value}.':'';
   final reply=rows.isEmpty?(q.malayalam?'ചേരുന്ന രേഖകൾ ഇല്ല.':'No matching records.'):q.malayalam?'${m.ml} $metric.$first':'$cap: $metric.$first';
   return GymReport(q,date,rows,metric,reply,cap,bars:grouped?numbers:const [],amount:m.money?sum:null);
 }
}
