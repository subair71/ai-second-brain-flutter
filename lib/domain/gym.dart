import 'models.dart';

enum GymBranch {
  dubaiMarina('Marina'),
  deira('Deira'),
  jumeirah('Jumeirah');

  const GymBranch(this.title);
  final String title;
}

const gymHistoryMonths = 24;

enum GymTopic {
  arrivals('Check-ins','ചെക്ക് ഇൻ','checked in|check in|checkin|വന്നവർ|വന്നു|എത്തിയ|ചെക്ക് ഇൻ|ചെക്കിൻ'),
  departures('Check-outs','ചെക്ക് ഔട്ട്','checked out|check out|checkout|പോയവർ|പോയി|പുറത്തു|ചെക്ക് ഔട്ട്|ചെക്കൗട്ട്'),
  inside('Inside now','ഇപ്പോൾ ജിമ്മിൽ','inside|still here|currently|ഇപ്പോൾ|ഇപ്പൊ|ഇന്നിപ്പോൾ'),
  attendance('Attendance','ഹാജർ','attendance|ഹാജർ|visits'),
  absent('Absent members','വരാത്തവർ','absent|not come|വരാത്ത|വന്നില്ല'),
  active('Active members','സജീവ അംഗങ്ങൾ','active member|സജീവ'),
  joins('New members','പുതിയ അംഗങ്ങൾ','new member|joined|പുതിയ അംഗ|ചേർന്ന'),
  expired('Expired plans','കാലാവധി കഴിഞ്ഞവ','expired|കഴിഞ്ഞവ'),
  expiring('Upcoming renewals','കാലാവധി തീരുന്നവ','expiring|expiry|expire soon|തീരുന്ന|കാലാവധി'),
  renewals('Renewals','പുതുക്കിയ അംഗങ്ങൾ','renew|പുതുക്കി'),
  dues('Fees due','ബാക്കി ഫീസ്','due|pending|unpaid|കുടിശ്ശിക|ബാക്കി'),
  payments('Payments','വരവ്','payment|revenue|collection|paid|വരവ്|വരുമാനം|അടച്ച'),
  trainers('Trainer workload','ട്രെയിനർമാർ','trainer|coach|ട്രെയിന'),
  sessions('Personal training','വ്യക്തിഗത പരിശീലനം','personal training|pt session|വ്യക്തിഗത'),
  classes('Class schedule','ഇന്നത്തെ ക്ലാസുകൾ','class|ക്ലാസ്|ക്ലാസു'),
  trials('Trial visits','ട്രയൽ സന്ദർശനങ്ങൾ','trial|ട്രയൽ'),
  leads('Enquiries','അന്വേഷണങ്ങൾ','enquir|inquir|lead|അന്വേഷണ'),
  peak('Peak hours','തിരക്കുള്ള സമയം','peak|busiest|തിരക്ക്|തിരക്കു'),
  pass('Membership pass','അംഗത്വ പാസ്','membership pass|gym pass|മെമ്പർഷിപ്പ് പാസ്|ജിം പാസ്'),
  profile('Member profile','അംഗത്തിന്റെ വിവരങ്ങൾ','profile|who is|ആരാണ്|വിവരങ്ങൾ'),
  fees('Fee history','ഫീസ് വിവരങ്ങൾ','fee|ഫീസ്|ഫീസു'),
  expenses('Expenses','ചെലവ്','expenses|expense|cost|ചെലവ്|ചിലവ്'),
  profit('Net income','ലാഭം','profit|net income|ലാഭം'),
  growth('Membership growth','പുതിയ അംഗങ്ങൾ','growth|വളർച്ച'),
  members('All members','അംഗങ്ങൾ','all members|എല്ലാ അംഗ'),
  ranking('Visit frequency','സന്ദർശനങ്ങൾ','most visits|frequency|most frequent');
  final String title,ml,terms;
  const GymTopic(this.title,this.ml,this.terms);
}
class GymRequest {
  final GymTopic topic;
  final String words,period,start,end,member,trainer,group,order,plan,category,after,before;
  final bool pdf,malayalam,chart;
  final int limit,minimum;
  const GymRequest(this.topic,this.words,{this.pdf=false,this.malayalam=false,this.period='default',
    this.start='',this.end='',this.member='',this.trainer='',this.group='',this.order='',this.limit=0,
    this.chart=false,this.plan='',this.category='',this.after='',this.before='',this.minimum=0});
  GymRequest copy(String text,{bool pdf=false,bool? ml,bool? chart})=>GymRequest(topic,text,
    member:member,period:period,start:start,end:end,trainer:trainer,group:group,order:order,
    limit:limit,minimum:minimum,category:category,plan:plan,after:after,before:before,
    chart:chart??this.chart,pdf:pdf,malayalam:ml??malayalam);
  Map<String,dynamic> get context=>{'topic':topic.name,'member':member,'period':period,'start':start,
    'end':end,'group':group,'trainer':trainer,'plan':plan,'category':category,'after':after,'before':before,
    'minimum':minimum,'order':order,'limit':limit};
}
abstract interface class GymInterpreter {
  Future<GymRequest> understand(String text,Attachment? voice,GymRequest? previous);
}
String dayKey(DateTime d)=>d.toIso8601String().substring(0,10);
DateTime dateOnly(DateTime d)=>DateTime.utc(d.year,d.month,d.day);
DateTime historyStart(DateTime d,{int months=12})=>DateTime.utc(d.year,d.month-months,d.day+1);
(DateTime,DateTime) datesFor(GymRequest q,DateTime today,{int historyMonths=12}){
 final d=dateOnly(today),y=d.year,m=d.month;
 final monday=d.subtract(Duration(days:d.weekday-1));
 final month=DateTime.utc(y,m);
 final next=monday.add(const Duration(days:7));
 final p=q.period=='default'?switch(q.topic){
   GymTopic.expiring=>'next7',GymTopic.growth=>'sixMonths',GymTopic.absent=>'twoWeeks',
   GymTopic.fees||GymTopic.ranking=>'year',GymTopic.payments||GymTopic.expenses||GymTopic.profit||GymTopic.joins||GymTopic.leads||GymTopic.renewals||GymTopic.dues=>'month',_=>'today'
 }:q.period;
 DateTime checked(String s){
   final parsed=DateTime.tryParse(s);
   if(parsed==null||dayKey(parsed)!=s)throw Exception('Use a valid calendar date.');
   return dateOnly(parsed);
 }
 final yesterday=d.subtract(const Duration(days:1));
 final range=switch(p){
   'today'=>(d,d),'yesterday'=>(yesterday,yesterday),
   'week'=>(monday,d),'lastWeek'=>(monday.subtract(const Duration(days:7)),monday.subtract(const Duration(days:1))),
   'twoWeeks'=>(d.subtract(const Duration(days:13)),d),
   'month'=>(month,d),'lastMonth'=>(DateTime.utc(y,m-1),DateTime.utc(y,m,0)),
   'compare'=>(DateTime.utc(y,m-1),d),
   'sixMonths'=>(DateTime.utc(y,m-5),d),'year'=>(historyStart(d),d),
   'twoYears'=>(historyStart(d,months:24),d),
   'nextWeek'=>(next,next.add(const Duration(days:6))),
   'next7'=>(d.add(const Duration(days:1)),d.add(const Duration(days:7))),
   'custom'=>(checked(q.start),checked(q.end.isEmpty?q.start:q.end)),
   _=>throw Exception('Please specify a date or date range.')
 };
 if(range.$1.isAfter(range.$2)||range.$1.isBefore(historyStart(d,months:historyMonths))||
    (range.$2.isAfter(d)&&q.topic!=GymTopic.expiring))throw Exception('Only the last $historyMonths months are available, plus upcoming renewals.');
 return range;
}
GymRequest? localGym(String input,GymRequest? previous){
 final s=input.toLowerCase().replaceAll('-',' ').trim();
 bool has(String p)=>RegExp(p).hasMatch(s);
 final pdf=has('pdf|പി[ .]*ഡി[ .]*എഫ്'),ml=has(r'[\u0D00-\u0D7F]');
 final graph=has('graph|chart|ഗ്രാഫ്');
 final id=RegExp(r'(?:#|number|no\.?|reg|നമ്പർ|നമ്പര്|member|id)\s*([0-9]{1,6})').firstMatch(s)?.group(1)??RegExp(r'^([0-9]{3})(?:\s|$)').firstMatch(s)?.group(1)??'';
 final member=id.isNotEmpty?id:has(r'\b(he|she|his|her|their|him|they)\b|അയാ|അവൻ|അവൾ|ഇയാ|അവന|അവള|ഇദ്ദേഹ')?previous?.member??'':'';
 final matches=GymTopic.values.where((e)=>e.terms.split('|').any(s.contains)).toList();
 GymTopic? t=matches.firstOrNull;
 if(has('വന്നിട്ട|വന്നോ|വരാറ|attend|came|did .*come|visited'))t=GymTopic.attendance;
 if(matches.contains(GymTopic.arrivals)&&matches.contains(GymTopic.departures))t=GymTopic.attendance;
 if(matches.contains(GymTopic.absent)||has('inactive|not visited|വരാത|വന്നിട്ടില്ല'))t=GymTopic.absent;
 if(matches.contains(GymTopic.inside)&&!matches.contains(GymTopic.departures))t=GymTopic.inside;
 if(has('profit|ലാഭം'))t=GymTopic.profit;
 if(has('growth|വളർച്ച'))t=GymTopic.growth;
 if(has('fees?|paid|ഫീസ്|അടച്ച')&&member.isNotEmpty)t=GymTopic.fees;
 if(has(r"\bpass\b|പാസ്"))t=GymTopic.pass;
 if(t==null&&(pdf||graph)&&previous!=null)return previous.copy(input,pdf:pdf,ml:ml,chart:graph||previous.chart);
 if(t==null&&member.isNotEmpty)t=GymTopic.profile;
 if(t==null)return null;
 final period=has('compare|comparison|അപേക്ഷിച്ച്|താരതമ്യം')?'compare':has('last month|കഴിഞ്ഞ മാസ')?'lastMonth':
  has('last week|കഴിഞ്ഞ ആഴ്ച')?'lastWeek':has('two weeks|14 days|രണ്ടാഴ്ച|രണ്ട് ആഴ്ച')?'twoWeeks':
  has('next week|അടുത്ത ആഴ്ച')?'nextWeek':has('this week|ഈ ആഴ്ച|ഈയാഴ്ച')?'week':
  has('24 months|twenty four months|two years|2 years|രണ്ട് വർഷ|രണ്ടു വർഷ|രണ്ടുവർഷ|24 മാസ')?'twoYears':
  has('six months|6 months|ആറ് മാസ|ആറുമാസ')?'sixMonths':has('12 months|year|വർഷം')?'year':
  has('this month|ഈ മാസ')?'month':has('yesterday|ഇന്നലെ')?'yesterday':has('today|ഇന്ന')?'today':'default';
 final limitMatch=RegExp(r'\btop\s+([0-9]{1,3})\b').firstMatch(s);
 final limit=limitMatch!=null?int.tryParse(limitMatch.group(1)!)??0:0;
 final order=has(r'\b(lowest|least|bottom)\b')?'asc':has(r'\b(highest|most|top)\b')?'desc':'';
 return GymRequest(t,input,member:member,period:period,malayalam:ml,pdf:pdf,chart:graph||period=='compare'||t==GymTopic.growth,limit:limit,order:order);
}
typedef GymRow=({String label,String value});
class GymReport{
 final GymRequest request;
 final GymBranch? branch;
 final String date,metric,reply,caption;
 final List<GymRow> rows;
 final List<int> bars;
 final int? amount;
 const GymReport(this.request,this.date,this.rows,this.metric,this.reply,this.caption,{this.bars=const [],this.amount,this.branch});
}
abstract interface class GymData {GymReport report(GymRequest request,DateTime day);}
