import 'dart:io';
import 'package:sqlite3/sqlite3.dart';
import '../domain/business.dart';
import '../domain/gym.dart';

String? demoDirectory;
Database openSnapshot(Sector s,DateTime day,Database Function() seed){
 final root=demoDirectory;
 if(root==null)return seed();
 final path='$root/bilvok-demo-${s.name}.db';
 if(File(path).existsSync()){
   final old=sqlite3.open(path);
   try{
     if(old.select('SELECT dt FROM demo_day').single['dt']==dayKey(day)){
       old.execute('PRAGMA query_only=ON');return old;
     }
   }on SqliteException catch(_){}
   old.dispose();
 }
 final source=seed();
 final temp=File('$path.new');
 if(temp.existsSync())temp.deleteSync();
 try{
   source.execute('PRAGMA query_only=OFF; CREATE TABLE demo_day(dt TEXT)');
   source.execute('INSERT INTO demo_day VALUES(?)',[dayKey(day)]);
   source.execute('VACUUM INTO ?',[temp.path]);
 }finally{source.dispose();}
 temp.renameSync(path);
 final saved=sqlite3.open(path);
 saved.execute('PRAGMA query_only=ON');
 return saved;
}

typedef DeskRow=Map<String,dynamic>;
mixin Desk {
 Database open(DateTime day);
 Sector get sector;
 List<DeskRow> list(DateTime day,{Measure? module,String search=''}) {
   final db=open(day);
   final dt=dayKey(day);
   if(module!=null){
     if(!sector.registers.contains(module))throw Exception('Unknown register.');
     return db.select('SELECT rowid AS id,* FROM tickets WHERE kind=? AND instr(lower(subject||" "||note||" "||stage),lower(?))>0 ORDER BY dt DESC,rowid DESC'.replaceAll('"',"'"),[module.name,search]).map((r)=>Map<String,dynamic>.from(r)).toList();
   }
   if(sector==Sector.gym){
     return db.select("""SELECT m.*,coalesce((SELECT sum(amount-paid) FROM bills b WHERE b.id=m.id),0) AS due,
       EXISTS(SELECT 1 FROM visits v WHERE v.id=m.id AND v.dt=? AND departed IS NULL) AS inside
       FROM members m WHERE instr(lower(m.name||' '||m.phone||' '||m.trainer),lower(?))>0 OR CAST(m.id AS TEXT)=? ORDER BY id""",[dt,search,search.replaceAll('#','')]).map((r)=>Map<String,dynamic>.from(r)).toList();
   }
   return db.select("""SELECT rowid AS id,*,(SELECT price FROM rates WHERE rates.ref=ledger.ref) AS unitPrice FROM ledger WHERE dt=? AND instr(lower(item||' '||client||' '||person||' '||status||' '||ref),lower(?))>0 ORDER BY item,ref""",[dt,search]).map((r)=>Map<String,dynamic>.from(r)).toList();
 }
 void apply(DateTime day,String action,{int id=0,Measure? module,String name='',String note='',int amount=0,String due='',String extra='',bool preview=false,Map<String,dynamic> values=const {}}){
   final db=open(day),dt=dayKey(day);
   name=name.trim();note=note.trim();
   void check(bool ok,[String msg='Check the selected record and values.']){if(!ok)throw Exception(msg);}
   check(amount>=0&&amount<=99999999&&name.length<=60&&note.length<=100);
   void exec(String sql,List<Object?> args)=>db.execute(sql,args);
   db.execute('PRAGMA query_only=OFF; BEGIN IMMEDIATE;');
   try{
     if(module!=null){
       check(sector.registers.contains(module));
       if(action=='Edit record'){
         check(name.isNotEmpty&&DateTime.tryParse(due)!=null&&dayKey(DateTime.parse(due))==due,'Check subject and due date.');
         exec('UPDATE tickets SET subject=?,note=?,amount=?,due=? WHERE rowid=? AND kind=?',[name,note,amount,due,id,module.name]);
       }else if(action=='Add record'){
         check(name.isNotEmpty,'Enter a name or reference.');
         check(DateTime.tryParse(due)!=null&&dayKey(DateTime.parse(due))==due,'Use YYYY-MM-DD for the due date.');
         exec('INSERT INTO tickets VALUES(?,?,?,?,?,?,?)',[module.name,dt,name,note,amount,due,module.stages.first]);
       }else{
         final old=db.select('SELECT stage FROM tickets WHERE rowid=? AND kind=?',[id,module.name]).single['stage'];
         check(module.stages.indexOf(action)==module.stages.indexOf(old as String)+1);
         exec('UPDATE tickets SET stage=? WHERE rowid=?',[action,id]);
       }
     }else if(sector==Sector.gym){
       if(action=='Add event'||action=='Edit event'){
         check(['classes','trials','leads'].contains(extra)&&name.isNotEmpty&&note.isNotEmpty,'Specify the event, name and time or details.');
         if(action=='Add event'){
           exec('INSERT INTO events VALUES(?,?,?,?)',[dt,extra,name,note]);
         }else{exec('UPDATE events SET label=?,details=? WHERE rowid=? AND dt=? AND kind=?',[name,note,id,dt,extra]);}
       }else if(action=='Add expense'||action=='Edit expense'){
         check(name.isNotEmpty&&amount>0,'Specify a category and amount in AED.');
         if(action=='Add expense'){
           exec('INSERT INTO costs VALUES(?,?,?)',[dt,name,amount]);
         }else{exec('UPDATE costs SET category=?,amount=? WHERE rowid=? AND dt=?',[name,amount,id,dt]);}
       }else if(action=='Add member'){
         check(name.isNotEmpty&&note.isNotEmpty,'Enter a name and demo phone number.');
         check(db.select('SELECT 1 FROM members WHERE phone=?',[note]).isEmpty,'This phone number already exists.');
         final price=extra=='Plus'?240:150;
         exec('INSERT INTO members(name,phone,trainer,plan,joined,expires,price) VALUES(?,?,?,?,?,?,?)',[name,note,values['person']??'Maya',extra=='Plus'?'Plus':'Basic',dt,dayKey(day.add(const Duration(days:29))),price]);
         exec("INSERT INTO bills VALUES(?,?,?,?, 'New')",[db.lastInsertRowId,dt,price,0]);
       }else{
         final m=db.select('SELECT * FROM members WHERE id=?',[id]).single;
         final expiry=m['expires'] as String;
         final active=db.select('SELECT * FROM visits WHERE id=? AND dt=? AND departed IS NULL',[id,dt]);
         switch(action){
           case 'Check in':
             check(expiry.compareTo(dt)>=0,'Renew the expired plan first.');
             check(active.isEmpty,'Already checked in.');
             exec("INSERT INTO visits VALUES(?,?,?,NULL,'Desk')",[id,dt,'20:30']);
           case 'Check out':
             check(active.isNotEmpty,'No open check-in.');
             exec("UPDATE visits SET departed='20:30' WHERE id=? AND dt=? AND departed IS NULL",[id,dt]);
           case 'Collect fees':
             check(db.select('SELECT 1 FROM bills WHERE id=? AND paid<amount',[id]).isNotEmpty,'No fees due.');
             exec('UPDATE bills SET paid=amount WHERE id=? AND paid<amount',[id]);
           case 'Renew 30 days':
             final start=expiry.compareTo(dt)<0?dateOnly(day).subtract(const Duration(days:1)):DateTime.parse('${expiry}T00:00:00Z');
             exec('UPDATE members SET expires=? WHERE id=?',[dayKey(start.add(const Duration(days:30))),id]);
             exec("INSERT INTO bills VALUES(?,?,?,?, 'Renewal')",[id,dt,m['price'],m['price']]);
           case 'Change plan':
             check(['Basic','Plus'].contains(extra));
             exec('UPDATE members SET plan=?,price=? WHERE id=?',[extra,extra=='Plus'?240:150,id]);
           case 'Edit profile':
             check(name.isNotEmpty&&note.isNotEmpty&&extra.isNotEmpty);
             check(db.select('SELECT 1 FROM members WHERE phone=? AND id<>?',[note,id]).isEmpty,'Phone number already registered.');
             exec('UPDATE members SET name=?,phone=?,trainer=? WHERE id=?',[name,note,extra,id]);
           default:throw Exception('Unknown member action.');
         }
       }
     }else{
       if(['Add product','Add job','Add case','Add room','Add site'].contains(action)){
         final product=action=='Add product',service=action=='Add job'||action=='Add case';
         check(note.isNotEmpty,'Specify a product, service, project or room.');
         if(!service)check(db.select('SELECT 1 FROM ledger WHERE dt=? AND lower(item)=lower(?)',[dt,note]).isEmpty,'This item already exists.');
         if(service)check(name.isNotEmpty&&extra.isNotEmpty,'Specify client, service and assignee.');
         final ref='D${db.select("SELECT max(rowid)+1 AS n FROM ledger").first["n"]}';
         final status=service?'Scheduled':product?'Stock':action=='Add room'?'Available':'Active';
         exec('INSERT INTO ledger VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)',[dt,name,note,extra,status,action=='Add case'?amount:0,0,0,0,values['days']??0,0,product?amount:0,ref]);
         if(product)exec('INSERT INTO rates VALUES(?,?,?)',[ref,values['price'],values['cost']]);
       }else{
       final r=db.select('SELECT * FROM ledger WHERE rowid=? AND dt=?',[id,dt]).single;
       final status=r['status'];
       void update(String changes,List<Object?> args)=>exec('UPDATE ledger SET $changes WHERE rowid=?',[...args,id]);
       switch(action){
         case 'Edit details':
           check(note.isNotEmpty||sector==Sector.cleaning&&status=='Absent');
           if([Sector.grocery,Sector.trading,Sector.construction,Sector.hotel].contains(sector))check(db.select('SELECT 1 FROM ledger WHERE dt=? AND lower(item)=lower(?) AND rowid<>?',[dt,note,id]).isEmpty,'Duplicate item.');
           update('client=?,item=?,person=?',[name,note,extra]);
         case 'Reassign':
           check(extra.isNotEmpty&&[Sector.cleaning,Sector.consultancy].contains(sector)&&status=='Scheduled','Choose a scheduled entry and assignee.');
           update('person=?',[extra]);
         case 'Set hours':
           check(sector==Sector.consultancy&&amount<=24);
           update('qty=?,cost=?',[amount,amount*95]);
         case 'Room ready':
           check(sector==Sector.hotel&&status=='Checked out','Only a checked-out room can be released.');
           update("status='Available',client=''",[]);
         case 'Change price':
           check(amount>0&&[Sector.grocery,Sector.trading].contains(sector));
           exec('UPDATE rates SET price=? WHERE ref=?',[amount,r['ref']]);
         case 'Set stock':
           check([Sector.grocery,Sector.trading].contains(sector));update('level=?',[amount]);
         case 'Collect balance':
           check((r['revenue'] as int)>r['paid']);update('paid=revenue',[]);
         case 'Sell units':case 'Restock':
           check([Sector.grocery,Sector.trading].contains(sector)&&amount>0);
           if(action=='Restock'){update('level=level+?',[amount]);break;}
           check(amount<=r['level'],'Not enough stock.');
           final rate=db.select('SELECT * FROM rates WHERE ref=?',[r['ref']]).single;
           final price=rate['price'] as int,cost=rate['cost'] as int;
           update('level=level-?,qty=qty+?,revenue=revenue+?,paid=paid+?,cost=cost+?',[amount,amount,price*amount,price*amount,cost*amount]);
         case 'Update progress':
           check(sector==Sector.construction&&amount<=100,'Use 0 to 100 percent.');update('level=?',[amount]);
         case 'Add workers':
           check(sector==Sector.construction&&amount>0&&amount<1000);
           update('qty=qty+?,labour=labour+?,cost=cost+?',[amount,amount*125,amount*125]);
         case 'Material expense':
           check(sector==Sector.construction&&amount>0);update('materials=materials+?,cost=cost+?',[amount,amount]);
         case 'Assign job':
           check(sector==Sector.cleaning&&status=='Cancelled'&&name.isNotEmpty&&note.isNotEmpty);
           update("client=?,item=?,status='Scheduled',person=?",[name,note,extra.isEmpty?r['person']:extra]);
         case 'Cancel job':
           check(sector==Sector.cleaning&&status=='Scheduled');update("status='Cancelled'",[]);
         case 'Complete job':case 'Close case':
           check((sector==Sector.cleaning||sector==Sector.consultancy)&&status=='Scheduled'&&amount>0);
           update("status='Completed',revenue=?",[amount]);
         case 'Guest check-in':
           check(sector==Sector.hotel&&status=='Available'&&name.isNotEmpty&&amount>0);
           update("client=?,status='Occupied',qty=1,revenue=revenue+?,cost=cost+85",[name,amount]);
         case 'Guest check-out':
           check(sector==Sector.hotel&&status=='Occupied'&&r['revenue']==r['paid'],'Collect the balance first.');
           update("status='Checked out',qty=0",[]);
         default:throw Exception('Unknown operation.');
       }
       }
     }
     db.execute(preview?'ROLLBACK':'COMMIT');
   }catch(_){db.execute('ROLLBACK');rethrow;}finally{db.execute('PRAGMA query_only=ON');}
 }
}
