import 'models.dart';

enum GymTopic {
  arrivals('Check-ins','ചെക്ക് ഇൻ','checked in|check in|checkin|വന്നവർ|വന്നു|എത്തിയ|ചെക്ക് ഇൻ|ചെക്കിൻ'),
  departures('Check-outs','ചെക്ക് ഔട്ട്','checked out|check out|checkout|പോയവർ|പോയി|പുറത്തു|ചെക്ക് ഔട്ട്|ചെക്കൗട്ട്'),
  inside('Inside now','ഇപ്പോൾ ജിമ്മിൽ','inside|still here|currently|ഇപ്പോൾ|ഇപ്പൊ|ഇന്നിപ്പോൾ'),
  attendance('Attendance','ഹാജർ','attendance|ഹാജർ|visits'),
  absent('Absent members','വരാത്തവർ','absent|not come|വരാത്ത|വന്നില്ല'),
  active('Active members','സജീവ അംഗങ്ങൾ','active member|സജീവ'),
  joins('New members','പുതിയ അംഗങ്ങൾ','new member|joined|പുതിയ അംഗ|ചേർന്ന'),
  expired('Expired plans','കാലാവധി കഴിഞ്ഞവ','expired|കഴിഞ്ഞവ'),
  expiring('Expiring in 7 days','ഏഴു ദിവസത്തിൽ തീരുന്നവ','expiring|expiry|expire soon|തീരുന്ന|കാലാവധി'),
  renewals('Renewals','പുതുക്കിയ അംഗങ്ങൾ','renew|പുതുക്കി'),
  dues('Fees due','ബാക്കി ഫീസ്','due|pending|unpaid|കുടിശ്ശിക|ബാക്കി'),
  payments('Payments today','ഇന്നത്തെ വരവ്','payment|revenue|collection|paid|വരവ്|വരുമാനം|അടച്ച'),
  trainers('Trainers on duty','ട്രെയിനർമാർ','trainer|coach|ട്രെയിന'),
  sessions('Personal training','വ്യക്തിഗത പരിശീലനം','personal training|pt session|വ്യക്തിഗത'),
  classes('Class schedule','ഇന്നത്തെ ക്ലാസുകൾ','class|ക്ലാസ്|ക്ലാസു'),
  trials('Trial visits','ട്രയൽ സന്ദർശനങ്ങൾ','trial|ട്രയൽ'),
  leads('Enquiries','അന്വേഷണങ്ങൾ','enquir|inquir|lead|അന്വേഷണ'),
  peak('Peak hours','തിരക്കുള്ള സമയം','peak|busiest|തിരക്ക്|തിരക്കു');
  final String title,ml,terms;
  const GymTopic(this.title,this.ml,this.terms);
}
class GymRequest {
  final GymTopic topic;
  final String words;
  final bool pdf,malayalam;
  const GymRequest(this.topic,this.words,{this.pdf=false,this.malayalam=false});
}
abstract interface class GymInterpreter {
  Future<GymRequest> understand(String text,Attachment? voice,GymTopic? previous);
}
GymRequest? localGym(String input,GymTopic? previous){
  final s=input.toLowerCase().replaceAll(RegExp(r'[-_]+'),' ').trim();
  if(RegExp('yesterday|tomorrow|last week|last month|ഇന്നലെ|നാളെ|കഴിഞ്ഞ ആഴ്ച').hasMatch(s))return null;
  final pdf=RegExp(r'pdf|p d f|പി[ .]*ഡി[ .]*എഫ്').hasMatch(s);
  final ml=RegExp(r'[\u0D00-\u0D7F]').hasMatch(input);
  final matches=GymTopic.values.where((e)=>e.terms.split('|').any(s.contains)).toList();
  GymTopic? topic=matches.firstOrNull;
  if(matches.contains(GymTopic.arrivals)&&matches.contains(GymTopic.departures))topic=GymTopic.attendance;
  if(matches.contains(GymTopic.absent))topic=GymTopic.absent;
  if(matches.contains(GymTopic.inside)&&!matches.contains(GymTopic.departures))topic=GymTopic.inside;
  if(topic==null&&pdf)topic=previous;
  return topic==null?null:GymRequest(topic,input,pdf:pdf,malayalam:ml);
}
typedef GymRow=({String label,String value});
class GymReport{
  final GymRequest request;
  final String date;
  final List<GymRow> rows;
  final int? amount;
  const GymReport(this.request,this.date,this.rows,[this.amount]);
  String get metric=>amount!=null?'INR $amount':request.topic==GymTopic.peak?rows.first.label:'${rows.length}';
  String get reply{
    final t=request.topic;
    final ml=request.malayalam;
    final names=[GymTopic.arrivals,GymTopic.departures,GymTopic.inside,GymTopic.absent,GymTopic.attendance].contains(t)?rows.map((e)=>e.label.split(' ').first).join(', '):'';
    final result=ml?'${t.ml}. $metric.':'${t.title}. $metric.';
    return names.isEmpty?result:'$result $names.';
  }
}
abstract interface class GymData {GymReport report(GymRequest request,DateTime day);}
