import 'package:sqlite3/sqlite3.dart';
import '../domain/gym.dart';

Database seedGym(DateTime day){
 final db=sqlite3.openInMemory();
 try{for(final _ in seedGymSteps(db,day)){}return db;}catch(_){db.dispose();rethrow;}
}
Iterable<int> seedGymSteps(Database db,DateTime day)sync*{
 final d=dateOnly(day),today=dayKey(d),start=dayKey(historyStart(d));
 db.execute('''
 BEGIN;
 CREATE TABLE days(dt TEXT PRIMARY KEY,n INTEGER);
 WITH RECURSIVE daysBack(dt,n) AS (SELECT '$today',0 UNION ALL SELECT date(dt,'-1 day'),n+1 FROM daysBack WHERE dt>'$start')
 INSERT INTO days SELECT * FROM daysBack;
 CREATE TABLE members(id INTEGER PRIMARY KEY,name TEXT,phone TEXT,trainer TEXT,plan TEXT,joined TEXT,expires TEXT,price INTEGER);
 ''');
 const first=['Asha','Ravi','Neha','Adil','Sara','Nikhil','Hiba','Vivek','Diya','Bilal','Meera','Maya','Deepak','Sameer','Lina','Zain','Noor','Fathima','Anoop','Sana','Riya','Ajay','John','Leena','Zoya'];
 const last=['Nair','Kumar','Roy','Ali','James','Das','Noor','Raj','Jose','Dev','Mathew','Paul','Shah','Varma','Thomas','Menon','Khan','Rao','George','Joseph'];
 const coaches=['Maya','Arjun','Zara','Naveen','Faisal','Reena','Akhil','Mary','Aman','Roshni'];
 final add=db.prepare('INSERT INTO members VALUES(?,?,?,?,?,?,?,?)');
 for(int i=1;i<=500;i++){
   if(i%50==0)yield i;
   final name=i==105?'Muhammad Shafeeq':'${first[(i-1)%25]} ${last[(i-1)~/25]}';
   final joined=i<=300?d.subtract(Duration(days:400+i)):d.subtract(Duration(days:(i*37)%365));
   final expiry=i%11==0&&joined.isBefore(d.subtract(const Duration(days:40)))?d.subtract(Duration(days:1+i%29)):d.add(Duration(days:1+(i*13)%31));
   final premium=i%4==0;
   add.execute([i,name,'000-555-${i.toString().padLeft(4,"0")}',coaches[(i*7+i~/13)%10],premium?'Plus':'Basic',dayKey(joined),dayKey(expiry),premium?240:150]);
 }
 add.dispose();
 db.execute('''
 CREATE TABLE visits(id INTEGER,dt TEXT,arrived TEXT,departed TEXT,method TEXT);
 CREATE INDEX perMember ON visits(id,dt);
 CREATE INDEX visitDate ON visits(dt);
 ''');
 for(int startDay=0;startDay<=d.difference(historyStart(d)).inDays;startDay+=7){
 yield startDay;
 db.execute('''
 INSERT INTO visits
 WITH slots AS (
 SELECT id,dt,n,CASE WHEN id=105 THEN 390 WHEN n=0 AND id%9=0 THEN 1180+id%40
 ELSE 330+((id*71+n*41)%780) END AS mins
 FROM (SELECT * FROM days WHERE n BETWEEN $startDay AND ${startDay+6}) CROSS JOIN members
 WHERE dt BETWEEN joined AND expires AND NOT(id%17=0 AND n<21)
 AND ((id*17+n*31+id*n*7+(id*id)%83)%101<39 OR (id=105 AND n%3=0) OR (id=1+n%7)))
 SELECT id,dt,printf('%02d:%02d',mins/60,mins%60) AS arrived,
 CASE WHEN n=0 AND mins+55+id%35>1230 THEN NULL ELSE printf('%02d:%02d',(mins+55+id%35)/60,(mins+55+id%35)%60) END AS departed,
 CASE WHEN id%3=0 THEN 'Biometric' WHEN id%3=1 THEN 'QR' ELSE 'Desk' END AS method
 FROM slots;
 ''');
 }
 yield 1;
 db.execute('''
 CREATE TABLE pt_sessions AS
 SELECT m.id AS member_id,d.dt,m.trainer,
 printf('%02d:%02d',7+(m.id+d.n)%12,(m.id%2)*30) AS slot,
 CASE WHEN d.n=0 AND (m.id+d.n)%3=0 THEN 'Scheduled' ELSE 'Completed' END AS status
 FROM members m JOIN days d ON d.dt BETWEEN m.joined AND m.expires
 WHERE m.id%5=0 AND (d.n=0 OR (m.id+d.n)%14=0);
 CREATE INDEX ptDate ON pt_sessions(dt,member_id);
 CREATE TABLE bills AS SELECT id,dt,price AS amount,
 CASE WHEN id%8=0 AND n<30 THEN 0 ELSE price END AS paid,
 CASE WHEN dt=joined THEN 'New' ELSE 'Renewal' END AS kind
 FROM members CROSS JOIN days WHERE dt>=joined AND dt<=expires
 AND (dt=joined OR (dt>joined AND substr(dt,9,2)=printf('%02d',1+(id%27))
 AND substr(dt,1,7)<>substr(joined,1,7)));
 CREATE INDEX billsByMember ON bills(id,amount,paid);
 CREATE INDEX billDate ON bills(dt,id);
 CREATE TABLE costs AS SELECT dt,'Salary' AS category,15800+n*2 AS amount FROM days WHERE substr(dt,9)='01'
 UNION ALL SELECT dt,'Rent',4800 FROM days WHERE substr(dt,9)='02'
 UNION ALL SELECT dt,'Electricity',960+n FROM days WHERE substr(dt,9)='05'
 UNION ALL SELECT dt,'Supplies',50+n%60 FROM days WHERE n%5=0;
 CREATE TABLE events AS SELECT dt,'classes' AS kind,'Yoga' AS label,'07:00' AS details FROM days
 UNION ALL SELECT dt,'classes','Strength','17:30' FROM days
 UNION ALL SELECT dt,'trials','Trial '||n,'10:30' FROM days WHERE n%2=0
 UNION ALL SELECT dt,'leads','Enquiry '||n,CASE WHEN n%2=0 THEN 'Trial' ELSE 'Follow up' END FROM days
 UNION ALL SELECT dt,'leads','Referral '||n,'Call back' FROM days WHERE n%3=0;
 COMMIT;
 PRAGMA query_only=ON;
 ''');
}
