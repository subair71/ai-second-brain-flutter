import 'package:sqlite3/sqlite3.dart';
import '../domain/gym.dart';
import 'gym_seed.dart';

import 'desk.dart';
import '../domain/business.dart';
class DemoGym with Desk implements GymData{
 final bool persistent;
 final GymBranch branch;
 DemoGym({this.persistent=false,this.branch=GymBranch.dubaiMarina});
 @override Sector get sector=>Sector.gym;
 @override Database open(DateTime day){
   if(_db==null||(!persistent&&_day!=dayKey(day))){
     close();
     final db=openSnapshot(sector,day,()=>seedGym(day,branch:branch),
       persistent:persistent,namespace:branch==GymBranch.dubaiMarina?'':branch.name);
     try{
       extendGymHistory(db,branch:branch);
     }catch(_){db.dispose();rethrow;}
     _db=db;
     _day=dayKey(day);
   }
   return _db!;
 }
 Database? _db;
 String _day='';
 void close(){_db?.dispose();_db=null;}
 @override GymReport report(GymRequest q,DateTime day){
   final today=dayKey(day);
   final db=open(day);
   final t=q.topic,ml=q.malayalam;
   final (from,to)=datesFor(q,day,historyMonths:gymHistoryMonths);
   final lo=dayKey(from),hi=dayKey(to);
   final span=lo==hi?lo:'$lo - $hi';
   final member=q.member.trim().replaceFirst(RegExp(r'^#'),'');
   ResultSet? person;
   if(member.isNotEmpty){
     final parsedId=int.tryParse(member);
     person=db.select('SELECT * FROM members WHERE id=? OR lower(name)=lower(?)',[parsedId??-1,member]);
     if(person.isEmpty&&parsedId==null){
       person=db.select("SELECT * FROM members WHERE lower(name) LIKE '%' || lower(?) || '%' ORDER BY id LIMIT 6",[member]);
       if(person.length>1){
         final matches=person.take(5).map((r)=>'#${r["id"]} ${r["name"]}').join(', ');
         throw Exception('Multiple members match "$member": $matches. Specify a member number.');
       }
     }
     if(person.length!=1)throw Exception('No exact member match. Use a registration number from the member desk.');
   }
   final m=person?.first;
   final who=m==null?'':'#${m["id"]} ${m["name"]}';
   final args=<Object?>[];
   final conditions=<String>[];
   void cond(String clause,Object? value){conditions.add(clause);args.add(value);}
   if(m!=null)cond('m.id=?',m['id']);
   if(q.trainer.isNotEmpty)cond('lower(m.trainer)=lower(?)',q.trainer);
   if(q.plan.isNotEmpty)cond('lower(m.plan)=lower(?)',q.plan);
   final nowOnly=[GymTopic.members,GymTopic.profile,GymTopic.active,GymTopic.trainers,GymTopic.expired,GymTopic.inside].contains(t);
   if(nowOnly&&lo!=today)throw Exception('This snapshot is only available for today.');
   final stamp=nowOnly?today:span;
   final money=[GymTopic.profit,GymTopic.payments,GymTopic.dues,GymTopic.expenses].contains(t);
   final visit=[GymTopic.arrivals,GymTopic.departures,GymTopic.attendance,GymTopic.inside,GymTopic.peak,GymTopic.ranking,GymTopic.sessions].contains(t);
   final external=[GymTopic.expenses,GymTopic.profit,GymTopic.leads,GymTopic.trials,GymTopic.classes].contains(t);
   if(external&&conditions.isNotEmpty)throw Exception('This report does not have a member or trainer filter.');
   if(!visit&&(q.after.isNotEmpty||q.before.isNotEmpty))throw Exception('Time filters apply to visits only.');
   if(q.category.isNotEmpty&&t!=GymTopic.expenses)throw Exception('Category applies to expenses only.');
   if(t==GymTopic.pass){
     if(m==null)throw Exception('Enter a member number for the pass.');
     final active=(m['expires'] as String).compareTo(today)>=0;
     final code=active?'Active':'Expired';
     return GymReport(q,today,[(label:'Member',value:who),(label:'Plan',value:m['plan'] as String),(label:'Valid until',value:m['expires'] as String),(label:'Status',value:code)],who,ml?'$who അംഗത്വ പാസ്. $code.':'$who. $code until ${m["expires"]}.','Demo membership pass',branch:branch);
   }
   if(t==GymTopic.profile){
     if(m==null)throw Exception('Please specify a member number.');
     final last=db.select('SELECT max(dt) AS lastDay FROM visits WHERE id=?',[m['id']]).first['lastDay'];
     final bal=db.select('SELECT coalesce(sum(amount-paid),0) AS due FROM bills WHERE id=?',[m['id']]).first['due'];
     final rows=<GymRow>[for(final k in ['phone','trainer','plan','joined','expires'])(label:k,value:'${m[k]}'),(label:'Last visit',value:'${last??"None"}'),(label:'Balance',value:'AED $bal')];
     return GymReport(q,today,rows,who,ml?'$who. പരിശീലകൻ ${m["trainer"]}. ബാക്കി $bal ദിർഹം.':'$who. Trainer ${m["trainer"]}. Balance AED $bal.','Member profile',branch:branch);
   }
   var source='members m',date='m.joined',label="printf('#%03d ',m.id)||m.name",value='m.plan',amount='1',hour="''";
   var group=q.group;
   if(group=='none')group='';
   bool dated=true;
   if(t==GymTopic.sessions){
     source='pt_sessions p JOIN members m ON m.id=p.member_id';date='p.dt';
     const clock='p.slot';
     hour="substr(p.slot,1,2)||':00'";
     for(final bound in [q.after,q.before]){
       if(bound.isNotEmpty&&!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(bound))throw Exception('Use HH:mm for visit times.');
     }
     if(q.after.isNotEmpty)cond('$clock>=?',q.after);
     if(q.before.isNotEmpty)cond('$clock<?',q.before);
     value="p.trainer||' '||p.slot||' ('||p.status||')'";
     if(lo!=hi||m!=null)value="p.dt||'  '||$value";
   }else if(visit){
     source='visits v JOIN members m USING(id)';date='v.dt';
     final clock=t==GymTopic.departures?'v.departed':'v.arrived';
     hour="substr($clock,1,2)||':00'";
     if(t==GymTopic.departures)conditions.add('v.departed IS NOT NULL');
     if(t==GymTopic.inside)conditions.add('v.departed IS NULL');
     for(final bound in [q.after,q.before]){
       if(bound.isNotEmpty&&!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(bound))throw Exception('Use HH:mm for visit times.');
     }
     if(q.after.isNotEmpty)cond('$clock>=?',q.after);
     if(q.before.isNotEmpty)cond('$clock<?',q.before);
     value=switch(t){
       GymTopic.arrivals||GymTopic.departures=>clock,
       _=>"v.arrived||' - '||coalesce(v.departed,'Inside')"
     };
     if(lo!=hi||m!=null)value="v.dt||'  '||$value";
     if(t==GymTopic.peak)group='hour';
     if(t==GymTopic.ranking)group='member';
   }else if([GymTopic.fees,GymTopic.dues,GymTopic.payments,GymTopic.renewals].contains(t)){
     source='bills b JOIN members m USING(id)';date='b.dt';
     if(t==GymTopic.dues)conditions.add('b.amount>b.paid');
     if(t==GymTopic.payments||t==GymTopic.renewals)conditions.add('b.paid>0');
     if(t==GymTopic.renewals)conditions.add("b.kind='Renewal'");
     amount=t==GymTopic.dues?'b.amount-b.paid':'b.paid';
     value="b.dt||'  '||CASE WHEN b.paid=0 THEN 'Due '||b.amount ELSE 'Paid '||b.paid END";
   }else if(t==GymTopic.expenses||t==GymTopic.profit){
     source=t==GymTopic.expenses?'costs c':"(SELECT dt, 'Payments' AS category, paid AS amount FROM bills WHERE paid>0 UNION ALL SELECT dt, category, -amount FROM costs) c";
     label='c.category';amount='c.amount';date='c.dt';value="c.dt||'  AED '||c.amount";
     if(q.category.isNotEmpty)cond('lower(c.category)=lower(?)',q.category);
     if(group.isEmpty)group=t==GymTopic.profit?'month':'category';
   }else if(external){
     source='events e';cond('e.kind=?',t.name);date='e.dt';label='e.label';value="e.dt||'  '||e.details";
   }else{
     dated=false;
     switch(t){
       case GymTopic.absent:
         cond('m.joined<=?',lo);cond('m.expires>=?',hi);
         conditions.add('NOT EXISTS(SELECT 1 FROM visits x WHERE x.id=m.id AND x.dt BETWEEN ? AND ?)');
         args.addAll([lo,hi]);value="'No visits'";break;
       case GymTopic.active:case GymTopic.trainers:
         cond('m.expires>=?',today);if(t==GymTopic.trainers)group='trainer';break;
       case GymTopic.expired:cond('m.expires<?',today);value='m.expires';break;
       case GymTopic.expiring:date='m.expires';value=date;dated=true;break;
       case GymTopic.growth:case GymTopic.joins:dated=true;value=date;if(t==GymTopic.growth)group='month';break;
       default:value="m.plan||' / '||m.trainer";
     }
   }
   if(dated){conditions.add('$date BETWEEN ? AND ?');args.addAll([lo,hi]);}
   if(q.period=='compare'||(q.chart&&group.isEmpty&&dated&&lo!=hi))group=q.period=='compare'||to.difference(from).inDays>45?'month':'day';
   if(group.isEmpty&&money&&m==null&&lo!=hi&&[GymTopic.payments,GymTopic.dues].contains(t))group='member';
   if(group.isEmpty&&visit&&m==null&&lo!=hi)group='member';
   if(group.isEmpty&&q.minimum>0&&visit)group='member';
   if((external&&['member','trainer','plan'].contains(group))||(!dated&&['day','month'].contains(group))||
     (group=='category'&&t!=GymTopic.expenses&&t!=GymTopic.profit)||(group=='hour'&&!visit))throw Exception('This grouping is not available for this report.');
   final where=conditions.isEmpty?'':'WHERE ${conditions.join(" AND ")}';
   final by=switch(group){
     'day'=>date,'month'=>"substr($date,1,7)",'member'=>label,'hour'=>hour,'trainer'=>'m.trainer',
     'plan'=>'m.plan','category'=>'c.category',''=>'',_=>throw Exception('Unsupported grouping.')
   };
   final grouped=by.isNotEmpty;
   final score=money?'sum($amount)':'count(*)';
   final sort=q.order=='asc'?'ASC':'DESC';
   final order=grouped?(q.order=='asc'||q.order=='desc'||!['day','month'].contains(group)?'total $sort, k':'k'):
     (t==GymTopic.sessions?'p.dt DESC, p.slot':visit?'v.dt DESC, v.arrived':dated?'$date DESC, k':'k');
   if(q.minimum>0&&!grouped)throw Exception('Choose a grouping for the minimum filter.');
   final having=grouped&&q.minimum>0?'HAVING $score>=?':'';
   if(having.isNotEmpty)args.add(q.minimum);
   final limit=q.limit>0?q.limit.clamp(1,500):1000;
   final query=grouped?'SELECT $by AS k,$score AS total FROM $source $where GROUP BY 1 $having':
     'SELECT $label AS k,$value AS detail,$amount AS total FROM $source $where';
   final result=db.select('$query ORDER BY $order LIMIT ?',[...args,limit+1]);
   final data=result.take(limit).toList();
   final bars=[for(final row in data)row['total'] as int];
   final rows=<GymRow>[for(final row in data)(label:row['k'].toString(),value:grouped?'${money?"AED ":""}${row["total"]}':row['detail'].toString())];
   final total=result.length>limit&&q.limit==0
     ? db.select('SELECT coalesce(sum(total),0) AS complete FROM ($query)',args).first['complete'] as int
     : bars.fold<int>(0,(a,b)=>a+b);
   final fee=t==GymTopic.fees&&m!=null&&!grouped;
   final caption=money?'AED':t==GymTopic.sessions?'Sessions':visit?'Visits':t==GymTopic.trainers?'Active members':grouped?'Records':'Entries';
   final metric=money?'AED $total':fee&&rows.isNotEmpty?rows.first.value.split('  ').last:'$total';
   final subject=who.isEmpty?'':'$who. ';
   final names=rows.take(3).map((r)=>r.label).join(', ');
   var reply=ml?'$subject${t.ml} · $metric.':'$subject${t.title} · $metric.';
   if(rows.isEmpty){
     reply=ml?'${subject}ഈ കാലയളവിൽ രേഖകളില്ല.':'${subject}No matching records for this period.';
   }else if(m!=null&&t==GymTopic.inside){
     reply=ml?'${subject}ഇപ്പോൾ ജിമ്മിലുണ്ട്.':'${subject}Currently inside.';
   }else if(m!=null&&t==GymTopic.sessions&&!grouped){
     reply=ml?'${subject}$total പേഴ്സണൽ ട്രെയിനിംഗ് സെഷനുകൾ. അവസാനമായി ${rows.first.value}.':'${subject}$total PT sessions. Latest: ${rows.first.value}.';
   }else if(m!=null&&visit&&!grouped){
     reply=ml?'${subject}$total ദിവസം ഹാജരായി. അവസാനമായി ${rows.first.value}.':'${subject}Visited on $total days. Latest: ${rows.first.value}.';
   }else if(fee){
     reply=ml?'${subject}ഏറ്റവും പുതിയ ഫീസ് വിവരങ്ങൾ: ${rows.first.value}.':'${subject}Latest fee record: ${rows.first.value}.';
   }else if(grouped&&q.period=='compare'&&rows.length==2){
     final diff=bars.last-bars.first;
     reply='${ml?t.ml:t.title}: ${rows.first.label} ${rows.first.value}, ${rows.last.label} ${rows.last.value}. ${ml?"വ്യത്യാസം":"Change"} ${diff>0?"+":""}$diff.';
   }else if(grouped){
     reply+=' ${rows.first.label}: ${rows.first.value}.';
   }else if(who.isEmpty&&!money){
     reply+=' $names${rows.length>3?" …":"."}';
   }
   if(result.length>limit)reply+=' Showing the first $limit results.';
   return GymReport(q,stamp,rows,metric,reply,fee?'Latest fee status':caption,bars:grouped?bars:const [],amount:money?total:null,branch:branch);
 }
}
