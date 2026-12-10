import 'package:sqlite3/sqlite3.dart';
import '../domain/business.dart';
import '../domain/gym.dart';

import 'desk.dart';
const groceries=['Rice','Milk','Eggs','Apples','Bread','Yogurt','Tomatoes','Tea','Coffee','Flour','Juice','Dates'];
const advice=['Company setup','Trade licence','Visa renewal','Tax filing','Accounting','Advisory'];
const clients=['Atlas Foods','Palm Retail','Oasis Mart','Sky Hotel','Cedar Homes','Al Noor','Pearl Office','Falcon LLC','Nova Suites','Metro Cafe','Bay Group','Sand Tower'];
const products=['Safety boots','Gloves','Toolbox','Cable reel','Paint','LED panel','Drill','Tiles','Hose','Valve','Tape','Pump'];
const cleaners=['Sara','Amina','Ravi','Nadia','Mary','Amal','Lina','Adil','Maya','Noor','Sam','Asha'];
const services=['Deep clean','Office','Move out','Villa'];
const sites=['Marina Tower','Creek Villas','Jumeirah Mall','Palm Offices','Deira Plaza','Bay Residences'];

Database _seed(Sector s,DateTime day){
 final db=sqlite3.openInMemory();
 try{for(final _ in seedLedgerSteps(db,s,day)){}return db;}catch(_){db.dispose();rethrow;}
}
Iterable<int> seedLedgerSteps(Database db,Sector s,DateTime day)sync*{
 db.execute('BEGIN; CREATE TABLE ledger(dt TEXT,client TEXT,item TEXT,person TEXT,status TEXT,qty INTEGER,revenue INTEGER,paid INTEGER,cost INTEGER,materials INTEGER,labour INTEGER,level INTEGER,ref TEXT);');
 final insert=db.prepare('INSERT INTO ledger VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)');
 try{
 final first=historyStart(day),last=dateOnly(day);
 for(var d=first;!d.isAfter(last);d=d.add(const Duration(days:1))){
   yield 1;
   final dt=dayKey(d),n=d.difference(first).inDays,age=last.difference(d).inDays;
   for(int i=0;i<(s==Sector.construction?6:s==Sector.hotel?24:12);i++){
     final k=n*137+i*83+n*i*13;
     final client=clients[(n+i*5)%12];
     final id='${s.name[0].toUpperCase()}${10001+n*12+i}';
     int paid(int sale)=>age<48&&k%5==0?sale~/2:sale;
     if(s==Sector.grocery){
       final units=3+k%27,price=4+i*2,sale=units*price;
       insert.execute([dt,client,groceries[i],'','Sold',units,sale,paid(sale),units*(price-2),1+(i*11+age)%39,0,5+(i*17+age*3)%90,id]);
     }else if(s==Sector.consultancy){
       final scheduled=age<5&&i%3==0;
       final hours=1+k%5,sale=scheduled?0:hours*270;
       insert.execute([dt,client,advice[(n+i)%6],cleaners[i%4],scheduled?'Scheduled':'Completed',hours,sale,paid(sale),hours*95,0,0,0,id]);
     }else if(s==Sector.hotel){
       final state=(n*7+i*3)%11;
       final status=state<2?'Available':state<4?'Checked out':'Occupied';
       final sale=state<2?0:220+(i%4)*90;
       insert.execute([dt,state<2?'':clients[i%12],'Room ${101+i}',['Standard','Deluxe','Suite','Family'][i%4],status,status=='Occupied'?1:0,sale,state<4?sale:paid(sale),state<2?0:85,0,0,0,id]);
     }else if(s==Sector.trading){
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
 db.execute('CREATE TABLE rates(ref TEXT PRIMARY KEY,price INTEGER,cost INTEGER)');
 if(s==Sector.grocery||s==Sector.trading)db.execute('INSERT INTO rates SELECT ref,revenue/qty,cost/qty FROM ledger WHERE dt=?',[dayKey(day)]);
 db.execute('CREATE TABLE tickets(kind TEXT,dt TEXT,subject TEXT,note TEXT,amount INTEGER,due TEXT,stage TEXT)');
 final add=db.prepare('INSERT INTO tickets VALUES(?,?,?,?,?,?,?)');
 for(final m in s.registers){
   yield 1;
   for(int n=0;n<365;n+=7){
     final i=n~/7;
     final subject=switch(s){Sector.construction=>sites[i%6],Sector.grocery=>groceries[i%12],Sector.hotel=>[Measure.kitchen,Measure.tables,Measure.events].contains(m)?'Table ${i%8+1}':'Room ${101+i%24}',Sector.trading=>products[i%12],_=>clients[i%12]};
     final note=switch(m){
       Measure.kitchen||Measure.service=>['Breakfast x 2','Rice bowl x 1','Coffee x 3'][i%3],
       Measure.safety||Measure.snags=>['Scaffold review','Floor marking','Site access'][i%3],
       Measure.materialsReq||Measure.boq=>['Cement 50 bags','Tiles 120 sqm','Steel 2 tons'][i%3],
       Measure.documents=>['Trade licence','Application form','Address proof'][i%3],
       Measure.roster||Measure.transport=>'${cleaners[i%12]} / 08:00',
       _=>'${m.title} #${100+i}'
     };
     add.execute([m.name,dayKey(last.subtract(Duration(days:n))),subject,note,25+(i*13)%400,dayKey(last.add(Duration(days:3-n))),m.stages[i%3]]);
   }
 }
 add.dispose();
 db.execute('CREATE INDEX byDate ON ledger(dt); CREATE INDEX ticketSearch ON tickets(kind,dt); COMMIT; PRAGMA query_only=ON;');
 }finally{insert.dispose();}
}

class BusinessStore with Desk implements GymData {
 @override Database open(DateTime day){
   if(_db==null||_date!=dayKey(day)){close();_db=openSnapshot(sector,day,()=>_seed(sector,day));_date=dayKey(day);}
   return _db!;
 }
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
   final db=open(day);
   if(m.flow.isNotEmpty){
     final records=db.select('''SELECT rowid AS ticket,* FROM tickets WHERE kind=? AND dt BETWEEN ? AND ? AND instr(lower(subject||' '||note||' '||stage),lower(?))>0 ORDER BY dt DESC,rowid DESC''',[m.name,lo,hi,q.filter]);
     final rows=<GymRow>[for(final t in records.take(q.limit>0?q.limit:records.length))(label:'#${t["ticket"]} ${t["dt"]} ${t["subject"]}',value:'${t["stage"]} / AED ${t["amount"]}')];
     return GymReport(q,date,rows,'${rows.length}',q.malayalam?'${m.ml}: ${rows.length}':'${m.title}: ${rows.length}. ${rows.isEmpty?"":rows.first.label+" "+rows.first.value}','Register entries');
   }
   final args=<Object?>[lo,hi];
   final where=<String>['dt BETWEEN ? AND ?'];
   if(q.filter.isNotEmpty){
     where.add("(?=lower(client) OR ?=lower(item) OR ?=lower(person) OR ?=lower(ref))");
     args.addAll(List.filled(4,q.filter.trim().toLowerCase()));
   }
   final condition=switch(m){
     Measure.orders=>'qty>0',Measure.expiry=>'materials<=7',Measure.occupied=>"status='Occupied'",Measure.vacant=>"status='Available'",Measure.arrivals=>"revenue>0",Measure.departures=>"status='Checked out'",Measure.low=>'level<20',Measure.bookings=>"status!='Absent'",Measure.completed=>"status='Completed'",Measure.pending=>"status='Scheduled'",Measure.cancelled=>"status='Cancelled'",Measure.absent=>"status='Absent'",Measure.staff=>"status!='Absent'",Measure.dues=>'revenue>paid',Measure.paid||Measure.sales=>'revenue>0',_=>'1=1'
   };
   where.add(condition);
   final value=switch(m){
     Measure.progress||Measure.stock||Measure.low=>'level',Measure.occupancy||Measure.hours||Measure.units||Measure.workers=>'qty',Measure.sales=>'revenue',Measure.dues=>'revenue-paid',Measure.paid=>'paid',Measure.cost=>'cost',Measure.profit=>'revenue-cost',Measure.materials=>'materials',Measure.labour=>'labour',_=>'1'
   };
   final permitted=['none','day','month','client','item',if([Sector.cleaning,Sector.consultancy,Sector.hotel].contains(sector))'person'];
   if(!permitted.contains(q.group)||q.limit<0||q.limit>500||!['default','asc','desc'].contains(q.order))throw Exception('Unsupported grouping or ranking.');
   final g=m==Measure.expiry?'none':m.snapshot?'item':q.group!='none'?q.group:q.chart||q.period=='compare'?(to.difference(from).inDays>31||q.period=='compare'?'month':'day'):'none';
   final grouped=g!='none';
   final key=switch(g){
     'month'=>'substr(dt,1,7)','day'=>'dt','client'=>'client','item'=>'item','person'=>'person',
     _=>switch(sector){
       Sector.hotel=>"dt||' '||item||' '||client||' '||status",
       Sector.grocery=>m==Measure.expiry?"item||' / '||materials||' days left'":"ref||' '||dt||' '||item",
       Sector.consultancy||Sector.cleaning=>"dt||' '||person||' '||status||' '||client||' '||item",
       Sector.construction=>"dt||' '||item",_=>"ref||' '||dt||' '||client||' '||item"
     }
   };
   final order=q.order=='asc'?'v ASC,k':q.order=='desc'?'v DESC,k':grouped?'k':'dt DESC,ref';
   final scalar=m==Measure.occupancy?(grouped?'CAST(round(avg(qty)*100) AS INTEGER)':'qty*100'):grouped?'sum($value)':value;
   final data=_db!.select("SELECT $key AS k,$scalar AS v FROM ledger WHERE ${where.join(' AND ')} ${grouped?'GROUP BY k':''} ORDER BY $order ${q.limit>0?'LIMIT ${q.limit}':''}",args);
   final numbers=[for(final row in data)row['v'] as int];
   final sum=numbers.fold<int>(0,(a,b)=>a+b);
   final mean=m==Measure.progress||m==Measure.occupancy;
   String format(int v)=>m.money?'AED $v':mean?'$v%':'$v';
   final rate=m==Measure.occupancy?db.select("SELECT coalesce(round(avg(qty)*100),0) AS rate FROM ledger WHERE ${where.join(' AND ')}",args).first['rate'] as num:0;
   final metric=numbers.isEmpty?'0':m==Measure.occupancy?format(rate.toInt()):mean?format((sum/numbers.length).round()):m==Measure.low?'${numbers.length}':format(sum);
   final rows=<GymRow>[for(final row in data)(label:row['k'].toString().trim(),value:format(row['v'] as int))];
   final cap=m==Measure.occupancy?'Occupancy rate':mean?'Average completion':m==Measure.low?'Products below 20 units':m==Measure.workers&&lo!=hi?'Worker-days':(m==Measure.staff||m==Measure.absent)&&lo!=hi?'Staff-days':m==Measure.dues?'Unpaid on invoices in range':m.title;
   final first=rows.isNotEmpty&&(!grouped||q.order!='default'||rows.length==1)?' ${rows.first.label} · ${rows.first.value}.':'';
   final reply=rows.isEmpty?(q.malayalam?'ചേരുന്ന രേഖകൾ ഇല്ല.':'No matching records.'):q.malayalam?'${m.ml} $metric.$first':'$cap: $metric.$first';
   return GymReport(q,date,rows,metric,reply,cap,bars:grouped?numbers:const [],amount:m.money?sum:null);
 }
}
