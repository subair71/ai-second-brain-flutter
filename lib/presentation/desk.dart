part of 'app.dart';

void openDesk(Sector s,[Measure? module])=>router.currentState!.push(MaterialPageRoute<void>(builder:(_)=>DeskScreen(s,module)));
Future<void> openGymMembers({GymTopic? queue,String search=''}) async{
 await router.currentState!.push(MaterialPageRoute<void>(
   builder:(_)=>DeskScreen(Sector.gym,null,initialQueue:queue,initialSearch:search)));
}
class DeskScreen extends HookConsumerWidget {
 final Sector sector;
 final Measure? module;
 final GymTopic? initialQueue;
 final String initialSearch;
 const DeskScreen(this.sector,this.module,{super.key,this.initialQueue,this.initialSearch=''});
 @override Widget build(BuildContext context,WidgetRef ref){
   final s=sector,m=module;
   final desk=ref.watch(deskProvider(s));
   final search=useTextEditingController(text:initialSearch);
   final queue=useState<GymTopic?>(initialQueue);
   final query=useState(initialSearch);
   final debounce=useRef<Timer?>(null);
   useEffect(()=>()=>debounce.value?.cancel(),const []);
   void setSearch(String value,{bool immediately=false}){
     debounce.value?.cancel();
     if(immediately||value.isEmpty){query.value=value;return;}
     debounce.value=Timer(const Duration(milliseconds:165),()=>query.value=value);
   }
   final gymTab=useState('members');
   final now=DateTime.now();
   final gym=s==Sector.gym;
   final tab=gymTab.value;
   final scope=(sector:s,module:m,day:dayKey(now),register:tab);
   final rows=ref.watch(deskRecords(scope));
   final memberQueue=gym&&tab=='members'?queue.value:null;
   final data=useMemoized(()=>filterDeskRecords(scope,rows,query.value,queue:memberQueue),
     [scope,rows,query.value,memberQueue]);
   void report(GymRequest q){
     try{go(50,(ref.read(sectorData(s)).report(q,DateTime.now()),false));}catch(e){say(e);}
   }
   DateTime currentTime(){
     final current=DateTime.now();
     if(dayKey(current)!=dayKey(now))throw Exception('A new day has started. Reopen this screen.');
     return current;
   }
   Future<void> bookSession([Map<String,dynamic>? member])async{
     final membersScope=(sector:s,module:m,day:scope.day,register:'members');
     final candidates=member==null?ref.read(deskRecords(membersScope)):<Map<String,dynamic>>[];
     final saved=await showDialog<bool>(context:context,builder:(_)=>_BookPtSession(
       member:member,find:(text)=>filterDeskRecords(membersScope,candidates,text),
       save:(id,slot)=>desk.apply(currentTime(),'Book PT session',id:id,note:slot)));
     if(saved!=true||!context.mounted)return;
     say('PT session booked');
   }
   Future<void> edit(String cmd,[Map<String,dynamic>? r])async{
     final form=await showDialog<List<String>>(context:context,builder:(_)=>DeskForm(cmd,r,m,gymKind:tab));
     if(form==null||!context.mounted)return;
     try{
       desk.apply(currentTime(),cmd,id:r?['id'] as int? ??0,module:m,name:form[0],note:form[1],amount:int.tryParse(form[2])??0,due:form[3],extra:form[4]);
       if(cmd.startsWith('Add ')){search.clear();setSearch('',immediately:true);}
       if(cmd=='Add member'){
         queue.value=null;
         final last=ref.read(deskRecords(scope)).last;
         search.text='#${last["id"]}';setSearch(search.text,immediately:true);
       }
       say('Saved in today’s demo');
     }catch(e){say(e);}
   }
   Widget entry(Map<String,dynamic> r){
     final id='${r["id"]}';
     String name,sub;
     final actions=<String>[];
     final details=<String>[];
     if(m!=null){
       name='#$id  ${r["subject"]}';sub='${r["stage"]}  ·  ${r["dt"]}';
       details.addAll(['${r["note"]}','Due ${r["due"]}  ·  AED ${r["amount"]}']);
       final i=m.stages.indexOf(r['stage']);
       if(i+1<m.stages.length)actions.add(m.stages[i+1]);
     }else if(gym&&tab=='expenses'){
       name='${r["name"]}';sub='AED ${r["amount"]}  ·  ${r["dt"]}';
       actions.add('Edit expense');
     }else if(gym&&tab=='sessions'){
       name='#${r["member_id"]}  ${r["member_name"]}';sub='${r["trainer"]}  ·  ${r["slot"]}  ·  ${r["status"]}';
       if(r['status']=='Scheduled')actions.addAll(['Complete PT session','Cancel PT session']);
     }else if(gym&&tab!='members'){
       name='${r["name"]}';sub='${r["details"]}  ·  ${r["dt"]}';
       actions.add('Edit event');
     }else if(gym){
       name='#$id  ${r["name"]}';sub='${r["plan"]}  ·  ${r["inside"]==1?"Inside":"Outside"}  ·  AED ${r["due"]} due';
       details.addAll(['${r["phone"]}  /  ${r["trainer"]}','Valid through ${r["expires"]}']);
       actions.addAll([r['inside']==1?'Check out':'Check in',if(r['due']>0)'Collect fees','Renew 30 days','Change plan','Edit profile']);
     }else{
       name=s==Sector.cleaning?'${r["person"]} / ${r["status"]}':s==Sector.consultancy?r['client']:r['item'];
       sub=switch(s){
         Sector.grocery||Sector.trading=>'${r["level"]} in stock  ·  ${r["qty"]} sold',
         Sector.construction=>'${r["level"]}% complete  ·  ${r["qty"]} workers',
         Sector.hotel=>'${r["person"]}  ·  ${r["status"]}',
         Sector.consultancy=>'${r["item"]}  ·  ${r["status"]}',
         _=>'${r["client"]} ${r["item"]}'
       };
       final bal=r['revenue']-r['paid'];
       details.addAll(['${r["ref"]}  /  ${r["client"]}','Revenue AED ${r["revenue"]}  ·  Balance AED $bal']);
       if(bal>0)actions.add('Collect balance');
       if(s==Sector.trading||s==Sector.grocery){
         details.add('Unit price AED ${r["unitPrice"]}');
         if(s==Sector.grocery)details.add('Expires in ${r["materials"]} days');
         actions.addAll(['Sell units','Restock']);
       }
       if(s==Sector.construction){
         details.addAll(['Materials AED ${r["materials"]}  /  Labour AED ${r["labour"]}','Gross profit AED ${r["revenue"]-r["cost"]}']);
         actions.addAll(['Update progress','Add workers','Material expense']);
       }
       if(s==Sector.cleaning){
         if(r['status']=='Scheduled')actions.addAll(['Complete job','Cancel job']);
         if(r['status']=='Cancelled')actions.add('Assign job');
       }
       if(s==Sector.consultancy){
         details.add('Consultant ${r["person"]}  /  ${r["qty"]} hours');
         if(r['status']=='Scheduled')actions.add('Close case');
       }
       if(s==Sector.hotel){
         if(r['status']=='Available')actions.add('Guest check-in');
         if(r['status']=='Occupied')actions.add('Guest check-out');
       }
     }
     return card(ExpansionTile(key:ValueKey('${s.name}-$tab-$id'),tilePadding:EdgeInsets.zero,childrenPadding:const EdgeInsets.only(bottom:12),shape:const Border(),collapsedShape:const Border(),
       title:txt(name,bold:true),subtitle:small(sub),children:[col([
         for(final line in details)if(line.isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:5),child:small(line)),
         gap(6),Wrap(spacing:7,runSpacing:8,children:[
           if(gym&&tab=='members')for(final t in [GymTopic.profile,GymTopic.pass,GymTopic.attendance,GymTopic.fees])
             chip(t==GymTopic.pass?'Pass PDF':t.title,tap:()=>report(GymRequest(t,'${t.title} #$id',member:id,pdf:t==GymTopic.pass,period:t==GymTopic.attendance?'month':'default'))),
           if(gym&&tab=='members'&&(r['expires'] as String).compareTo(dayKey(now))>=0)
             chip('Book PT session',tap:()=>bookSession(r)),
           for(final a in actions)chip(a,tap:()=>edit(a,r))
         ])
       ])]),padding:12);
   }
   final gymAddCmd=tab=='members'?'Add member':tab=='expenses'?'Add expense':['classes','trials','leads'].contains(tab)?'Add event':'';
   final branch=gym?ref.watch(gymBranchProvider).title:s.title;
   return frame([top(m?.title??s.deskTitle),
     small('$branch  /  ${dayKey(now)}  ·  Sample records reset daily. Use fictional details only.'),gap(12),
     if(gym)...[
       SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
         for(final t in [('members','Members'),('expenses','Expenses'),('classes','Classes'),('trials','Trials'),('leads','Leads'),('sessions','PT')])
           Padding(padding:const EdgeInsets.only(right:7),child:chip(t.$2,active:tab==t.$1,tap:(){gymTab.value=t.$1;search.clear();setSearch('',immediately:true);}))
       ])),gap(12)
     ],
     if(m==null&&!gym)...[
       txt('Registers',bold:true),gap(7),
       Wrap(spacing:6,runSpacing:7,children:[for(final t in s.registers)chip(t.title,tap:()=>openDesk(s,t))]),gap(14)
     ],
     if(m!=null)...[small(m.stages.join('  →  ')),gap(9),small('Tracking only. Register amounts do not post to the sales ledger.'),gap(12)],
     field(search,gym&&tab=='members'?'Member number, name or phone':'Search records',changed:(v)=>setSearch(v.trim())),
     if(gym&&tab=='members')Padding(padding:const EdgeInsets.only(top:10),child:Wrap(spacing:6,runSpacing:6,children:[
       for(final option in <(GymTopic?,String)>[(null,'All members'),(GymTopic.inside,'Inside now'),
         (GymTopic.dues,'Fees due'),(GymTopic.expiring,'Expiring in 7 days'),(GymTopic.expired,'Expired')])
         ChoiceChip(label:Text(option.$2),selected:queue.value==option.$1,onSelected:(_){queue.value=option.$1;})
     ])),
     head('${data.length} records',m==null?null:action('Report',()=>report(WorkQuery(s,m,m.title,period:'year',filter:query.value)))),
     if(data.isEmpty)small('No matches. Clear the search or try another name.'),
   ],rowCount:data.length,rowBuilder:(_,i)=>Padding(padding:const EdgeInsets.only(bottom:8),child:entry(data[i])),bottom:m!=null?button('Add record',()=>edit('Add record'),icon:'Plus'):gym&&gymAddCmd.isNotEmpty?button(gymAddCmd,()=>edit(gymAddCmd),icon:'Plus'):gym&&tab=='sessions'?button('Book PT session',()=>bookSession(),icon:'Plus'):null);
 }
}

class DeskForm extends HookWidget{
 final String command;
 final Map<String,dynamic>? row;
 final Measure? module;
 final String gymKind;
 const DeskForm(this.command,this.row,this.module,{super.key,this.gymKind='classes'});
 @override Widget build(BuildContext context){
   final a=command,r=row;
   final profile=a=='Edit profile',member=a=='Add member',ticket=a=='Add record',job=a=='Assign job',guest=a=='Guest check-in';
   final expense=a=='Add expense'||a=='Edit expense',event=a=='Add event'||a=='Edit event',fees=a=='Collect fees';
   final named=profile||member||ticket||job||guest||expense||event;
   final second=profile||member||ticket||job||event;
   final numeric=guest||ticket||expense||fees||['Sell units','Restock','Material expense','Update progress','Add workers','Complete job','Close case'].contains(a);
   final name=useTextEditingController(text:profile||expense||event?(r?['name']?.toString()??''):'');
   final note=useTextEditingController(text:profile?(r?['phone']?.toString()??''):event?(r?['details']?.toString()??''):'');
   final value=useTextEditingController(text:ticket?'0':fees?'${r?["due"]??0}':expense?(r?['amount']?.toString()??''):'');
   final due=useTextEditingController(text:dayKey(DateTime.now().add(const Duration(days:7))));
   final extra=useTextEditingController(text:profile?(r?['trainer']?.toString()??'Maya'):event?(r?['kind']?.toString()??gymKind):'Basic');
   final plan=useState(r?['plan']=='Plus'),error=useState('');
   final hint=switch(a){'Sell units'||'Restock'=>'Units','Update progress'=>'Completion %','Add workers'=>'Workers at AED 125 each','Collect fees'=>'Amount to collect (AED ${r?["due"]??0} due)',_=>'Amount in AED'};
   final summary=switch(a){
     'Collect balance'=>'Record AED ${r!["revenue"]-r["paid"]} as received?',
     'Renew 30 days'=>'Add 30 days and record AED ${r?["price"]} as paid?',
     'Check in'||'Check out'=>'$a ${r?["name"]} at the current time?',
     'Complete PT session'=>'Mark the ${r?["slot"]} session for ${r?["member_name"]} as completed?',
     'Cancel PT session'=>'Cancel the ${r?["slot"]} session for ${r?["member_name"]} and release the slot?',
     'Change plan'=>'Current plan: ${r?["plan"]}. The new rate applies at the next renewal.',
     'Guest check-out'=>'Check out the guest and mark the room for turnover?',
     _=>module!=null?'Move ${r?["subject"]} to $a?':'Confirm $a for ${r?["ref"]}?'
   };
   void save(){
     final number=int.tryParse(value.text.trim());
     if(named&&name.text.trim().isEmpty||second&&!ticket&&note.text.trim().isEmpty||profile&&extra.text.trim().isEmpty){error.value='Fill in the required fields.';return;}
     if(numeric&&(number==null||number<0||number==0&&!ticket&&a!='Update progress')){error.value='Enter a valid whole number.';return;}
     final selectedPlan=plan.value?'Plus':'Basic';
     if(a=='Change plan'&&selectedPlan==r?['plan']){error.value='Choose the new membership plan.';return;}
     Navigator.pop(context,[name.text,note.text,value.text.trim(),due.text,member||a=='Change plan'?selectedPlan:extra.text.trim()]);
   }
   return AlertDialog(scrollable:true,title:Text(a),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(!named&&!numeric)Text(summary),
     if(named)...[field(name,ticket?'Subject / site / reference':guest?'Guest name':job?'Client':expense?'Expense category (e.g. Supplies)':event?'Label (e.g. Yoga)':'Member name'),gap(10)],
     if(second)...[field(note,ticket?'Notes / owner / quantity':job?'Service':event?'Time or details':'Demo phone'),gap(10)],
     if(profile)field(extra,'Trainer'),
     if(member||a=='Change plan')tabs('Basic 150','Plus 240',plan.value,()=>plan.value=false,()=>plan.value=true),
     if(numeric)...[small(hint),field(value,hint,type:TextInputType.number)],
     if(ticket)...[gap(10),small('Due date'),field(due,'YYYY-MM-DD')],
     if(error.value.isNotEmpty)txt(error.value,color:red)
   ]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:save,child:const Text('Confirm'))]);
 }
}

class _BookPtSession extends HookWidget {
 final Map<String,dynamic>? member;
 final List<Map<String,dynamic>> Function(String) find;
 final void Function(int,String) save;
 const _BookPtSession({required this.member,required this.find,required this.save});

 @override Widget build(BuildContext context){
   final selected=useState<Map<String,dynamic>?>(member);
   final search=useTextEditingController();
   final query=useState('');
   final slot=useState<TimeOfDay?>(null);
   final error=useState('');
   final candidates=useMemoized(()=>selected.value!=null||query.value.isEmpty?
     <Map<String,dynamic>>[]:find(query.value).take(6).toList(),[query.value,selected.value]);
   final row=selected.value;
   Future<void> chooseTime()async{
     final time=await showTimePicker(context:context,initialTime:slot.value??TimeOfDay.now());
     if(time!=null&&context.mounted){slot.value=time;error.value='';}
   }
   void confirm(){
     final time=slot.value;
     if(row==null||time==null){error.value='Choose a member and a start time.';return;}
     final hhmm='${time.hour.toString().padLeft(2,"0")}:${time.minute.toString().padLeft(2,"0")}';
     try{
       save(row['id'] as int,hhmm);
       Navigator.pop(context,true);
     }catch(e){
       error.value=e.toString().replaceFirst('Exception: ','');
     }
   }
   return AlertDialog(scrollable:true,title:const Text('Book PT session'),
     content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
       if(row==null)...[
         field(search,'Member number, name or phone',changed:(text){query.value=text.trim();error.value='';}),
         if(query.value.isNotEmpty&&candidates.isEmpty)small('No matching members.'),
         for(final person in candidates)ListTile(contentPadding:EdgeInsets.zero,
           title:Text('#${person["id"]}  ${person["name"]}'),subtitle:Text('Trainer · ${person["trainer"]}'),
           onTap:(){selected.value=person;error.value='';}),
       ]else...[
         txt('#${row["id"]}  ${row["name"]}',bold:true),
         small('Trainer · ${row["trainer"]}'),
         if(member==null)Align(alignment:Alignment.centerLeft,child:TextButton(onPressed:(){
           selected.value=null;error.value='';
         },child:const Text('Choose another member'))),
       ],
       gap(14),small('Today · 30 minutes'),
       OutlinedButton.icon(onPressed:chooseTime,icon:const Icon(Icons.schedule),
         label:Text(slot.value?.format(context)??'Choose start time')),
       if(error.value.isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:txt(error.value,color:red)),
     ]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),
       FilledButton(onPressed:confirm,child:const Text('Book session'))]);
 }
}
