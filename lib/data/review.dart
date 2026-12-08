import 'dart:convert';
import '../domain/voice.dart';
import '../domain/business.dart';
import '../domain/gym.dart';
import 'desk.dart';

class ChangeService {
 final Desk desk;
 ChangeService(this.desk);
 Review prepare(VoiceChange request,DateTime now){
   final s=desk.sector,a=request.action,f=request.fields,dt=dayKey(now);
   void require(bool ok,String message){if(!ok)throw Exception(message);}
   require(request.sector==s&&s.operations.contains(a),'Unsupported action for this business.');
   String get(String key,[String fallback='']){
     final v=f[key];
     if(v==null||v=='')return fallback;
     require(v is String&&v.trim().isNotEmpty&&v.length<=100&&!RegExp(r'[\x00-\x1F]').hasMatch(v),'Invalid $key.');
     return (v as String).trim();
   }
   int number(String key,[int? fallback]){
     final v=f[key]??fallback;
     require(v is int&&v>=0&&v<=9999999,'Specify $key as a whole number.');
     return v as int;
   }
   final ticket=['Add record','Edit record','Advance record'].contains(a);
   final event=['Add event','Edit event'].contains(a);
   final expense=['Add expense','Edit expense'].contains(a);
   final create=['Add product','Add member','Add event','Add expense','Add site','Add job','Add case','Add room','Add record'].contains(a);
   final module=ticket?s.registers.where((m)=>m.name==get('register')).firstOrNull:null;
   require(!ticket||module!=null,'Name the register, e.g. ${s.registers.firstOrNull?.title}.');
   require(ticket||get('register').isEmpty,'Use one command per register.');
   final target=get('target').replaceFirst(RegExp(r'^#'),'').trim().toLowerCase();
   final category=get('category');
   final db=desk.open(now);
   List<DeskRow> candidates(){
     if(event||expense){
       final rows=event?db.select('SELECT rowid AS id,* FROM events WHERE dt=? AND kind=?',[dt,category]):db.select('SELECT rowid AS id,* FROM costs WHERE dt=?',[dt]);
       return rows.map((r)=>Map<String,dynamic>.from(r)).toList();
     }
     return desk.list(now,module:module);
   }
   DeskRow resolve(){
     if(create)return {};
     require(target.isNotEmpty,'Repeat with an exact name, member number or record reference.');
     final list=candidates();
     bool match(Object? v)=>v!=null&&v.toString().toLowerCase()==target;
     final primary=list.where((r)=>ticket||s==Sector.gym?match(r['id']):match(r['ref'])).toList();
     final found=primary.isNotEmpty?primary:list.where((r)=>ticket?match(r['subject']):event?match(r['label']):expense?match(r['category']):s==Sector.gym?match(r['name'])||match(r['phone']):match(r['item'])||match(r['client'])||match(r['person'])||s==Sector.hotel&&r['item'].toString().toLowerCase()=='room $target').toList();
     require(found.isNotEmpty,'No exact match for "$target". Use the reference shown in ${s.deskTitle}.');
     if(found.length>1){
       final ids=found.take(5).map((r)=>r['ref']??'#${r["id"]}').join(', ');
       throw Exception('Multiple matches. Repeat the command with one reference: $ids');
     }
     return found.single;
   }
   final row=resolve();
   final id=row['id'] as int? ??0;
   String nextID(String table)=>'#${db.select("SELECT coalesce(max(rowid),0)+1 AS n FROM $table").first["n"]}';
   String identity(){
     if(create)return ticket?nextID('tickets'):event?nextID('events'):expense?nextID('costs'):s==Sector.gym?nextID('members'):'D${nextID("ledger").substring(1)}';
     if(ticket)return '#$id · ${row["subject"]}';
     if(event||expense)return '#$id · ${row["label"]??row["category"]}';
     if(s==Sector.gym)return '#$id · ${row["name"]}';
     return [row['ref'],row['item'],row['client'],row['person']].where((v)=>v!='').join(' · ');
   }
   final ref=identity();
   var cmd=a,name='',note='',extra='',due='',amount=0;
   final details=<String>[];
   final values=<String,dynamic>{};
   void line(String key,Object? before,Object? after){
     if(after==null||after==''||after==before)return;
     details.add('$key  ${before==null||before==""?"":"$before → "}$after');
   }
   if(ticket){
     name=get('name',row['subject']??'');note=get('note',row['note']??'');
     due=get('due',row['due']??dayKey(now.add(const Duration(days:7))));
     amount=number('amount',row['amount']??0);
     if(a=='Advance record'){
       final stages=module!.stages;
       final i=stages.indexOf(row['stage']);
       require(i>=0&&i<stages.length-1,'This record is already complete.');
       cmd=stages[i+1];
       require(get('stage',cmd).toLowerCase()==cmd.toLowerCase(),'Next allowed stage is $cmd.');
       line('Stage',row['stage'],cmd);
     }else{
       require(get('stage').isEmpty,'Change status separately using Advance record.');
       line('Subject',row['subject'],name);line('Notes',row['note'],note);line('Due',row['due'],due);line('AED',row['amount'],amount);
     }
   }else if(event||expense){
     name=get('name',row[event?'label':'category']??'');
     line('Name',row[event?'label':'category'],name);
     if(event){
       extra=category;note=get('note',row['details']??'');
       line(category,row['details'],note);
     }else{
       amount=number('amount',row['amount']);line('AED',row['amount'],amount);
     }
   }else if(s==Sector.gym){
     switch(a){
       case 'Add member':case 'Edit profile':
         name=get('name',row['name']??'');note=get('phone',row['phone']??'');
         final trainer=get('person',row['trainer']??'Maya');
         require(RegExp(r'^[+0-9() -]{5,24}$').hasMatch(note),'Specify the demo phone number digit by digit.');
         line('Member',row['name'],name);line('Phone',row['phone'],note);line('Trainer',row['trainer'],trainer);
         if(create){
           extra=get('plan','Basic');
           require(['Basic','Plus'].contains(extra),'Choose Basic or Plus.');
           values['person']=trainer;
           details.add('$extra · AED ${extra=="Plus"?240:150} due · 30 days');
         }else{
           require(get('plan').isEmpty,'Use Change plan separately.');extra=trainer;
         }
       case 'Change plan':
         extra=get('plan');line('Plan',row['plan'],extra);
         if(details.isNotEmpty)details.add('Next renewal AED ${extra=="Plus"?240:150}');
       case 'Check in':case 'Check out':details.add('$a · $dt at demo time 20:30');
       case 'Renew 30 days':
         require(number('days',30)==30&&number('amount',row['price'])==row['price'],'Only a paid 30-day renewal at the plan rate is available.');
         details.add('Extend by 30 days · AED ${row["price"]} paid');
       case 'Collect fees':
         require(number('amount',row['due'])==row['due'],'Full balance only. AED ${row["due"]} due.');
         details.add('Record full payment of AED ${row["due"]}');
     }
   }else{
     switch(a){
       case 'Add product':case 'Add site':case 'Add room':case 'Add job':case 'Add case':case 'Assign job':case 'Edit details':
         name=get('client',row['client']??'');note=get('item',get('name',row['item']??''));extra=get('person',row['person']??'');
         if(a=='Add room'&&RegExp(r'^\d+$').hasMatch(note))note='Room $note';
         if(a=='Add room'&&extra.isEmpty)extra='Standard';
         line('Client',row['client'],name);line('Item',row['item'],note);line('Staff / type',row['person'],extra);
         if(a=='Add product'){
           final price=number('price'),cost=number('cost');
           require(price>0,'Specify the unit price.');
           amount=number('quantity');values.addAll({'cost':cost,'price':price});
           details.add('$amount units · price AED $price · cost AED $cost');
           if(s==Sector.grocery){values['days']=number('days');details.add('Expires in ${values["days"]} days');}
         }
         if(a=='Add case'){amount=number('quantity',0);require(amount<=24,'Up to 24 hours.');details.add('$amount hours');}
         if(a=='Assign job')details.add('Cancelled → Scheduled');
       case 'Collect balance':
         final balance=row['revenue']-row['paid'];
         require(number('amount',balance)==balance,'Full payment only. AED $balance due.');
         details.add('Record AED $balance paid');
       case 'Reassign':extra=get('person');line('Assignee',row['person'],extra);
       case 'Update progress':case 'Add workers':case 'Set stock':case 'Set hours':case 'Restock':case 'Sell units':
         amount=number('quantity');
         final old=row[a=='Set hours'||a=='Add workers'?'qty':'level'] as int;
         final updated=switch(a){'Sell units'=>old-amount,'Restock'||'Add workers'=>old+amount,_=>amount};
         line(a=='Update progress'?'Progress %':a=='Set hours'?'Hours':a=='Add workers'?'Workers':'Stock',old,updated);
         if(a=='Add workers')details.add('Labour cost +AED ${amount*125}');
         if(a=='Sell units')details.add('Paid sale · AED ${amount*row["unitPrice"]}');
       case 'Change price':amount=number('price');line('Unit price AED',row['unitPrice'],amount);
       case 'Guest check-in':case 'Complete job':case 'Close case':case 'Material expense':
         if(a=='Guest check-in'){name=get('name');line('Guest',null,name);}
         amount=number('amount');details.add('${a=="Material expense"?"Cost":"Charge"} AED $amount');
       case 'Cancel job':case 'Guest check-out':case 'Room ready':details.add('${row["status"]} → $a');
     }
   }
   require(details.isNotEmpty,'No changed values. Repeat with the new details.');
   void apply(DateTime day,bool preview)=>desk.apply(day,cmd,id:id,module:module,name:name,note:note,extra:extra,due:due,amount:amount,values:values,preview:preview);
   apply(now,true);
   return Review(request,'${module==null?"":"${module.title} · "}$a',details.join('\n'),ref,now,(day){
     require(identical(db,desk.open(day))&&identity()==ref&&jsonEncode(resolve())==jsonEncode(row),'This record changed. Ask again before confirming.');
     apply(day,false);
   });
 }
}
