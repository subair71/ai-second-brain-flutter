part of 'app.dart';

void openDesk(Sector s,[Measure? module])=>router.currentState!.push(MaterialPageRoute<void>(builder:(_)=>DeskScreen(s,module)));
class DeskScreen extends HookConsumerWidget {
 final Sector sector;
 final Measure? module;
 const DeskScreen(this.sector,this.module,{super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final s=sector,m=module;
   final desk=ref.watch(deskProvider(s));
   final search=useTextEditingController();
   final query=useState(''),count=useState(20),revision=useState(0);
   final now=DateTime.now();
   final data=useMemoized(()=>desk.list(now,module:m,search:query.value),[revision.value,query.value,dayKey(now)]);
   final gym=s==Sector.gym;
   void report(GymRequest q){
     try{go(50,(ref.read(sectorData(s)).report(q,DateTime.now()),false));}catch(e){say(e);}
   }
   Future<void> edit(String cmd,[Map<String,dynamic>? r])async{
     final form=await showDialog<List<String>>(context:context,builder:(_)=>DeskForm(cmd,r,m));
     if(form==null||!context.mounted)return;
     try{
       if(dayKey(DateTime.now())!=dayKey(now))throw Exception('A new demo day has started. Reopen this screen.');
       desk.apply(now,cmd,id:r?['id'] as int? ??0,module:m,name:form[0],note:form[1],amount:int.tryParse(form[2])??0,due:form[3],extra:form[4]);
       revision.value++;
       if(cmd.startsWith('Add ')){search.clear();query.value='';}
       if(cmd=='Add member'){
         final last=desk.list(now).last;
         search.text='#${last["id"]}';query.value=search.text;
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
     }else if(gym){
       name='#$id  ${r["name"]}';sub='${r["plan"]}  ·  ${r["inside"]==1?"Inside":"Outside"}  ·  AED ${r["due"]} due';
       details.addAll(['${r["phone"]}  /  ${r["trainer"]}','Valid through ${r["expires"]}']);
       actions.addAll([r['inside']==1?'Check out':'Check in',if(r['due']>0)'Collect fees','Renew 30 days','Edit profile']);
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
     return card(ExpansionTile(key:ValueKey('${s.name}-$id'),tilePadding:EdgeInsets.zero,childrenPadding:const EdgeInsets.only(bottom:12),shape:const Border(),collapsedShape:const Border(),
       title:txt(name,bold:true),subtitle:small(sub),children:[col([
         for(final line in details)if(line.isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:5),child:small(line)),
         gap(6),Wrap(spacing:7,runSpacing:8,children:[
           if(gym)for(final t in [GymTopic.profile,GymTopic.pass,GymTopic.attendance,GymTopic.fees])
             chip(t==GymTopic.pass?'Pass PDF':t.title,tap:()=>report(GymRequest(t,'${t.title} #$id',member:id,pdf:t==GymTopic.pass,period:t==GymTopic.attendance?'month':'default'))),
           for(final a in actions)chip(a,tap:()=>edit(a,r))
         ])
       ])]),padding:12);
   }
   return frame([top(m?.title??s.deskTitle),
     small('${s.title}  /  ${dayKey(now)}  ·  Sample records reset daily. Use fictional details only.'),gap(12),
     if(m==null&&!gym)...[
       txt('Registers',bold:true),gap(7),
       Wrap(spacing:6,runSpacing:7,children:[for(final t in s.registers)chip(t.title,tap:()=>openDesk(s,t))]),gap(14)
     ],
     if(m!=null)...[small(m.stages.join('  →  ')),gap(9),small('Tracking only. Register amounts do not post to the sales ledger.'),gap(12)],
     field(search,gym?'Member number, name or phone':'Search records',changed:(v){query.value=v.trim();count.value=20;}),
     head('${data.length} records',m==null?null:action('Report',()=>report(WorkQuery(s,m,m.title,period:'year',filter:query.value)))),
     if(data.isEmpty)small('No matches. Clear the search or try another name.'),
     for(final r in data.take(count.value))...[entry(r),gap(8)],
     if(count.value<data.length)action('Show more',()=>count.value+=20)
   ],bottom:m!=null||gym?button(gym?'Add member':'Add record',()=>edit(gym?'Add member':'Add record'),icon:'Plus'):null);
 }
}

class DeskForm extends HookWidget{
 final String command;
 final Map<String,dynamic>? row;
 final Measure? module;
 const DeskForm(this.command,this.row,this.module,{super.key});
 @override Widget build(BuildContext context){
   final a=command,r=row;
   final profile=a=='Edit profile',member=a=='Add member',ticket=a=='Add record',job=a=='Assign job',guest=a=='Guest check-in';
   final named=profile||member||ticket||job||guest;
   final second=profile||member||ticket||job;
   final numeric=guest||ticket||['Sell units','Restock','Material expense','Update progress','Add workers','Complete job','Close case'].contains(a);
   final name=useTextEditingController(text:profile?r!['name']:''),note=useTextEditingController(text:profile?r!['phone']:'');
   final value=useTextEditingController(text:ticket?'0':'');
   final due=useTextEditingController(text:dayKey(DateTime.now().add(const Duration(days:7))));
   final extra=useTextEditingController(text:profile?r!['trainer']:'Basic');
   final plan=useState(false),error=useState('');
   final hint=switch(a){'Sell units'||'Restock'=>'Units','Update progress'=>'Completion %','Add workers'=>'Workers at AED 125 each',_=>'Amount in AED'};
   final summary=switch(a){
     'Collect fees'=>'Collect AED ${r?["due"]} for all unpaid invoices? Payments use the original invoice date.',
     'Collect balance'=>'Record AED ${r!["revenue"]-r["paid"]} as received?',
     'Renew 30 days'=>'Add 30 days and record AED ${r?["price"]} as paid?',
     'Check in'||'Check out'=>'$a ${r?["name"]} at the demo time of 20:30?',
     'Guest check-out'=>'Check out the guest and mark the room for turnover?',
     _=>module!=null?'Move ${r?["subject"]} to $a?':'Confirm $a for ${r?["ref"]}?'
   };
   void save(){
     final number=int.tryParse(value.text.trim());
     if(named&&name.text.trim().isEmpty||second&&!ticket&&note.text.trim().isEmpty||profile&&extra.text.trim().isEmpty){error.value='Fill in the required fields.';return;}
     if(numeric&&(number==null||number<0||number==0&&!ticket&&a!='Update progress')){error.value='Enter a valid whole number.';return;}
     Navigator.pop(context,[name.text,note.text,value.text.trim(),due.text,member?(plan.value?'Plus':'Basic'):extra.text.trim()]);
   }
   return AlertDialog(scrollable:true,title:Text(a),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(!named&&!numeric)Text(summary),
     if(named)...[field(name,ticket?'Subject / site / reference':guest?'Guest name':job?'Client':'Member name'),gap(10)],
     if(second)...[field(note,ticket?'Notes / owner / quantity':job?'Service':'Demo phone'),gap(10)],
     if(profile)field(extra,'Trainer'),
     if(member)tabs('Basic 150','Plus 240',plan.value,()=>plan.value=false,()=>plan.value=true),
     if(numeric)...[small(hint),field(value,hint,type:TextInputType.number)],
     if(ticket)...[gap(10),small('Due date'),field(due,'YYYY-MM-DD')],
     if(error.value.isNotEmpty)txt(error.value,color:red)
   ]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:save,child:const Text('Confirm'))]);
 }
}
