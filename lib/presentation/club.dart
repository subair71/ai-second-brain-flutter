part of 'gym_app.dart';

const clubSections=<String,String>{
 'Membership':'Members|Add member|Profiles|Pass|Edit name|Edit phone|Add photo|Add document|Documents|Emergency contact|Set birthday|Change plan|Freeze|Unfreeze|Renew|Transfer|Link family|Family memberships|Enable cross-branch|Disable cross-branch|Guest pass|Trial pass|Guest passes|Trial passes|Signups|Plans|Expiry|Expired|Frozen|Renewals',
 'Attendance':'Inside now|Check-ins|Check-outs|Attendance|Check in|Check out|Close open visits|Visit methods|Inactive|Peak hours|Automatic checkout|Set capacity|Set absence rule',
 'Money':'Collections|Dues|Record payment|Payments|Invoices|Invoice PDF|Expenses|Add expense|Payment request|Profit|Comparison|Monthly trend|Set VAT|VAT summary|Create coupon|Coupons|Apply coupon',
 'Coaching':'Trainers|Add trainer|Assign trainer|Trainer shift|Trainer shifts|Trainer performance|PT package|PT balances|Log PT session|PT sessions|Record progress|Progress',
 'Team':'Staff|Add staff|Set salary|Payroll|Set commission|Commission|Clock in|Clock out|Set permission|Branch permissions',
 'Classes':'Classes|Schedule class|Recurring class|Book class|Bookings|Waitlist|Cancel booking|Cancel class|Set cancellation window',
 'Store':'Products|Low stock|Add product|Restock|Change price|Sell|Sales|Suppliers|Add supplier|Equipment|Add equipment|Maintenance',
 'Communication':'Consents|Opt in|Opt out|Birthday list|Draft reminder|Draft campaign|Message drafts|Schedule reminder|Scheduled reminders',
 'Insights':'Briefing|Churn risk|Forecast|Business insights|Review alerts|Marketing ideas|Attendance forecast|Renewal leads|Set opening briefing',
 'Settings':'Subscriptions|Update subscription|Audit log'
};
const localeNav={
 'English':['Home','Members','Voice','Finance','More'],
 'മലയാളം':['ഹോം','അംഗങ്ങൾ','വോയ്സ്','ഫീസ്','കൂടുതൽ'],
 'العربية':['الرئيسية','الأعضاء','الصوت','المالية','المزيد'],
 'हिन्दी':['होम','सदस्य','आवाज़','वित्त','अन्य']
};
String cleanError(Object e)=>e.toString().replaceFirst('FormatException: ','').replaceFirst('Exception: ','');
class ClubPage extends HookConsumerWidget{
 final Future<void> Function()? onSwitch;
 const ClubPage({super.key,this.onSwitch});
 @override Widget build(BuildContext context,WidgetRef ref){
   final club=ref.watch(clubProvider);
   return club.when(data:(v)=>ClubShell(v,key:ValueKey(v.tenantId),onSwitch:onSwitch),loading:()=>const Scaffold(body:Center(child:CircularProgressIndicator())),error:(e,_)=>Scaffold(body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[title('Gym workspace'),small('Unable to load your gym. ${cleanError(e)}'),button('Retry',()=>ref.invalidate(clubProvider)),if(onSwitch!=null)action('Switch gym',onSwitch!)]))));
 }
}
class ClubShell extends HookConsumerWidget{
 final Club db;
 final Future<void> Function()? onSwitch;
 const ClubShell(this.db,{super.key,this.onSwitch});
 @override Widget build(BuildContext context,WidgetRef ref){
  final branches=db.branches,brand=Color(db.brandColor);
  final tab=useState(0),branch=useState(branches.length==2?1:0),role=useState('Owner'),lang=useState('English'),nightMode=useState(false);
  final query=useTextEditingController(),input=useTextEditingController(),filter=useState('');
  final memberQueue=useState('Members');
  void resetMemberSearch(){query.clear();filter.value='';memberQueue.value='Members';}
  final busy=useState(false),mic=useState(false),speech=useState(true);
  final handsFree=useState(true);
  final startNext=useRef<Future<void> Function()?>(null);
  final lastBrief=useRef('');
  final previous=useRef<RowData?>(null),draft=useState<RowData?>(null),timer=useRef<Timer?>(null);
  final output = useState('');
  final history = useState(<({String who, String words})>[]);
  final fullVoice = useState(false), phase = useState(VoicePhase.ready);
  final seconds = useState(0), voiceError = useState('');
  final transcript = useState(''), reply = useState('');
  final session = useRef(0), utterance = useRef(0);
  final reading = useRef(false);
  final owner = useRef<Object?>(null);
  final volume = useValueNotifier<double>(0);
  final meter = useRef<StreamSubscription<double>?>(null);
  final latest = useRef<({ClubReport report, int branch, String date, int pass})?>(null);
  final device=ref.read(deviceProvider),speaker=ref.read(gymSpeechProvider);
  final voiceEnabled=ref.watch(workspaceProvider.select((workspace)=>workspace.flag('voice',true)));
  final b=branch.value,r=role.value;
  final nav=localeNav[lang.value]!;

  final dk=nightMode.value;
  final bg=dk?const Color(0xff431420):const Color(0xfffaf8f3),fg=dk?white:ink,surface=dk?const Color(0xff512430):white,accentColor=dk?Color.lerp(brand,white,.6)!:brand;
  Widget text(String v,{double size=14,bool bold=false,Color? color})=>Text(v,style:TextStyle(fontFamily:'IronSans',fontSize:size,fontWeight:bold?FontWeight.w600:FontWeight.w400,color:color??fg));
  Widget panel(Widget w)=>Material(color:surface,borderRadius:BorderRadius.circular(22),clipBehavior:Clip.antiAlias,child:Padding(padding:const EdgeInsets.all(16),child:w));
  Widget heading(String v)=>Padding(padding:const EdgeInsets.only(top:20,bottom:10),child:text(v,size:18,bold:true));
  bool currentVoice(int id) => context.mounted && fullVoice.value && session.value == id;
  void addTurn(String who, String words) {
    if (words.trim().isEmpty) return;
    history.value = [...history.value.skip(math.max(0, history.value.length - 11)), (who: who, words: words)];
  }
  void clear(){utterance.value++;reading.value=false;unawaited(speaker.stop());previous.value=null;draft.value=null;latest.value=null;history.value=[];output.value='';reply.value='';transcript.value='';voiceError.value='';resetMemberSearch();input.clear();}
  void stopInputMeter() {
    final subscription = meter.value;
    meter.value = null;
    if (subscription != null) unawaited(subscription.cancel().catchError((Object _) {}));
    timer.value?.cancel();
  }
  void endSession() {
    session.value++;
    utterance.value++;
    reading.value=false;
    stopInputMeter();
    final capture = owner.value;
    owner.value = null;
    if (capture != null) unawaited(device.sessionMic.discard(capture).catchError((Object _) {}));
    unawaited(speaker.stop());
    mic.value = false;
    fullVoice.value = false;
    phase.value = VoicePhase.ready;
  }
  void voiceFailure(Object e) {
    voiceError.value = cleanError(e);
    phase.value = VoicePhase.failed;
  }
  Future<void> guard(Future<void> Function() work)async{
    if(busy.value)return;busy.value=true;
    try{await work();}catch(e){if(context.mounted){output.value=cleanError(e);say(e);}}
    finally{if(context.mounted)busy.value=false;}
  }
  useEffect(() {
    final lifecycle = AppLifecycleListener(onPause: () {
      if (context.mounted && fullVoice.value) endSession();
    });
    return () {
      lifecycle.dispose();
      session.value++;
      utterance.value++;
      stopInputMeter();
      final capture = owner.value;
      if (capture != null) unawaited(device.sessionMic.discard(capture).catchError((Object _) {}));
      unawaited(speaker.stop());
    };
  }, []);
  Future<void> read(String value) async {
    if (!speech.value) return;
    final voice = fullVoice.value, id = session.value, ticket = ++utterance.value;
    var locale = lang.value;
    reading.value=true;
    bool valid() => context.mounted && utterance.value == ticket && speech.value && (!voice || currentVoice(id));
    try {
      if (voice) phase.value = VoicePhase.processing;
      var translated = value;
      try { translated = await ref.read(gymBrain).translate(value, locale); }
      catch (_) {
        locale = 'English';
        if (valid() && voice) voiceError.value = 'Translation unavailable. Reading the original reply.';
      }
      if (!valid()) return;
      if (voice) {
        if (draft.value == null) reply.value = translated;
        phase.value = VoicePhase.speaking;
      }
      await speaker.speakLocale(translated, {'English':'en-IN','മലയാളം':'ml-IN','العربية':'ar-AE','हिन्दी':'hi-IN'}[locale]!);
      if(valid() && voice && handsFree.value){
        reading.value=false;
        phase.value=VoicePhase.ready;
        final next=startNext.value;
        if(next!=null)unawaited(next());
      }
    } catch (_) {
      if (valid()) {
        if (voice) voiceError.value = 'Audio playback is unavailable. Your reply is shown here.';
        else say('Speech unavailable. Your report is ready.');
      }
    } finally {
      if (valid()) {
        reading.value=false;
        if (voice && phase.value==VoicePhase.speaking) phase.value = VoicePhase.ready;
      }
    }
  }
  void interrupt() {
    utterance.value++;
    reading.value=false;
    unawaited(speaker.stop());
    if (phase.value == VoicePhase.speaking || phase.value == VoicePhase.processing) phase.value = VoicePhase.ready;
  }
  Future<void> save(ClubReport report,int branchId,String date,{int pass=0})async{
    final doc=pw.Document();
    String basic(String s)=>s.replaceAll(RegExp(r'[^\x20-\x7E]'),' ');
    final rows=report.lines;
    if(rows.length>2000){say('Choose a shorter date range to export up to 2,000 rows.');return;}
    for(int k=0;k<math.max(1,rows.length);k+=18){
      final group=rows.skip(k).take(18).toList();
      if(k%72==0)await Future<void>.delayed(Duration.zero);
      doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4,build:(_)=>pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
       pw.Text('${basic(db.gymName)}    /    ${branches[branchId]}'),pw.SizedBox(height:16),
       pw.Text(basic(report.title),style:pw.TextStyle(fontSize:24,fontWeight:pw.FontWeight.bold)),
       pw.Text(basic('$date   -   ${report.summary}')),pw.SizedBox(height:16),
       if(pass!=0)pw.BarcodeWidget(barcode:pw.Barcode.qrCode(),data:'${db.tenantId}-$pass-${db.members[pass]!["expires"]}',width:145,height:145),
       for(final line in group)pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:5),child:pw.Text(basic(line),maxLines:2,style:const pw.TextStyle(fontSize:10))),
       pw.Spacer(),pw.Text('${basic(db.gymName)}   /   Page ${k~/18+1}')
      ])));
    }
    final bytes=await doc.save();
    if(context.mounted&&await device.saveFile(Attachment('Gym-${report.title.replaceAll(" ","-")}-${db.dt}.pdf','application/pdf',bytes)))say('PDF ready');
  }
  Future<void> reportPage(ClubReport report,int dest,String date,bool pdf,{int pass=0})async{
    final peak=report.chart.fold<int>(1,(a,v)=>math.max(a,v.abs()));
    if(pdf)await save(report,dest,date,pass:pass);
    if(!context.mounted)return;
    await Navigator.push<void>(context,MaterialPageRoute(builder:(ctx)=>Scaffold(backgroundColor:bg,appBar:AppBar(backgroundColor:bg,foregroundColor:fg,title:text(report.title,size:20,bold:true),actions:[IconButton(onPressed:()=>read(report.summary),icon:const Icon(Icons.volume_up_outlined))]),
     body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:680),child:Column(children:[
      Expanded(child:ListView.builder(padding:const EdgeInsets.all(18),itemCount:1+report.lines.length,itemBuilder:(_,i){
       if(i==0)return panel(col([text('${branches[dest]}   /   $date',color:accentColor),gap(8),text(report.summary,bold:true,size:23),
        if(pass!=0)...[gap(),Center(child:QrImageView(backgroundColor:white,data:'${db.tenantId}-$pass-${db.members[pass]!["expires"]}',size:176))],
        if(report.lines.isEmpty)text('No matching records.')])); 
       final line=report.lines[i-1];
       return Padding(padding:const EdgeInsets.only(top:7),child:panel(col([text(line),if(i<=report.chart.length)...[gap(9),LinearProgressIndicator(value:report.chart[i-1].abs()/peak,color:report.chart[i-1]<0?red:purple,minHeight:6)]])));
      })),
      Padding(padding:const EdgeInsets.all(16),child:button('Save PDF',()async{try{await save(report,dest,date,pass:pass);}catch(e){say(e);}},icon:'FileText'))
     ])))))));
  }
  Future<void> decide(bool yes)async{
    final voice = fullVoice.value, id = session.value;
    final a=draft.value;if(a==null)return;
    if(yes){
      ensure(DateTime.now().millisecondsSinceEpoch-numOf(a['review'])<300000,'Review expired. Cancel and repeat.');
      await ref.read(clubProvider.notifier).commit(a,r,db);
    }
    if(!context.mounted)return;
    draft.value=null;input.clear();previous.value=null;
    output.value=yes?'Saved · ${a["op"]} · ${branches[numOf(a["branch"])]}':'Cancelled. No changes made.';
    if(yes&&a['op']=='Add member')output.value+=' · #${db.members.length+1}';
    addTurn(db.gymName, output.value);
    if (voice && !currentVoice(id)) return;
    reply.value = output.value;
    if (voice) phase.value = VoicePhase.ready;
    unawaited(read(output.value));
  }
  Future<void> execute(RowData data,{bool voice=false})async{
    final sessionId = session.value;
    final a=Map<String,dynamic>.of(data);
    final op=a['op'].toString();
    if(a['member']!=null&&numOf(a['member'])==0&&RegExp(r'^#?0+$').hasMatch(a['member'].toString()))a.remove('member');
    int dest=numOf(a['branch']??b);
    ensure(dest>=0&&dest<branches.length,'Select a branch.');
    if(r!='Owner')ensure(dest==b,'This demo role is scoped to the selected branch.');
    if(a['branch']==null)dest=b;
    if(op=='Dashboard'||op=='Select branch'){if(fullVoice.value)endSession();branch.value=dest;tab.value=0;clear();return;}
    if(op=='Export PDF'){ensure(previous.value!=null,'Open a report first.');await execute({...previous.value!,'pdf':true},voice:voice);return;}
    ensure(db.can(r,op),'This role cannot use $op.');
    if(op=='Invoice PDF'&&a['period']==null)a['period']='24 months';
    if(a['transcript']!=null&&RegExp(r'[\u0D00-\u0D7F]').hasMatch(a['transcript'].toString()))lang.value='മലയാളം';
    if(r=='Member')a['member']=105;
    if(a['member']!=null&&numOf(a['member'])==0){a['search']=a.remove('member');}
    if(a['search']!=null&&(writes.containsKey(op)||['Profiles','Pass'].contains(op))){
      final found=db.members.values.where((m)=>db.visible(m,r,dest)&&m['name'].toString().toLowerCase()==a['search'].toString().toLowerCase()).toList();
      ensure(found.length==1,'Give the exact member number.');a['member']=found.single['id'];
    }
    if(writes.containsKey(op)){
      if(dest==0&&a['member']!=null)dest=numOf(db.members[numOf(a['member'])]?['branch']);
      ensure(dest!=0,'Select a branch for this change.');
      final payload=<String,dynamic>{'op':op,'branch':dest,'review':DateTime.now().millisecondsSinceEpoch};
      for(final k in writes[op]!.split(' ').where((k)=>k.isNotEmpty)){
       if(['product','class','trainer','staff'].contains(k)&&a[k]!=null&&numOf(a[k])==0){
        final source=k=='product'?db.products:k=='class'?db.classes:db.staff;
        final hits=source.values.where((v)=>v['branch']==dest&&v['name'].toString().toLowerCase().split(' ${branches[dest].toLowerCase()}').first==a[k].toString().toLowerCase()).toList();
        ensure(hits.length==1,'Give the $k ID.');a[k]=hits.single['id'];
       }
       if(k=='method')a[k]??='Desk';
       if(k=='destination'&&numOf(a[k])>0&&numOf(a[k])<branches.length)a[k]=branches[numOf(a[k])];
       ensure(a[k]!=null&&a[k].toString().trim().isNotEmpty,'Please include $k for $op.');
       payload[k]=a[k].toString().trim();
      }
      if(op=='Add photo'||op=='Add document'){
        final file=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:op=='Add photo'?['jpg','png','jpeg']:['pdf','jpg','png'],withData:true);
        if(!context.mounted||(voice&&!currentVoice(sessionId)))return;
        if(file==null){if(voice)phase.value=VoicePhase.ready;return;}
        final f=file.files.single;
        ensure(f.bytes!=null&&f.size<=300000,'Choose a file under 300 KB.');
        payload['data']=base64Encode(f.bytes!);payload['file']=f.name;
      }
      final check=Club.copy(db,ref.read(clubProvider.notifier).clock());
      check.apply(payload,r);
      if(!context.mounted)return;
      latest.value=null;draft.value=payload;tab.value=2;
      final m=db.members[numOf(payload['member'])];
      final change=op=='Renew'?' · AED ${numOf(m?["fee"])*numOf(payload["months"])} due':op=='Sell'?' · AED ${numOf(db.products[numOf(payload["product"])]?["price"])*numOf(payload["quantity"])}':op=='Draft campaign'?' · ${check.records.last["name"]}':'';
      output.value='$op · ${branches[dest]}${m==null?"":" · ${db.label(m)}"}$change';
      reply.value='';
      if(voice)phase.value=VoicePhase.ready;
      if(voice)unawaited(read('${output.value}. ${payload.entries.where((e)=>!["review","data","branch","op"].contains(e.key)).map((e)=>"${e.key} ${e.value}").join(", ")}. Confirm or cancel?'));
      return;
    }
    ensure(catalog.containsKey(op),'Choose an available report.');
    final id=numOf(a['member']);
    final period=a['period']?.toString()??(['Monthly trend','Forecast','Attendance forecast','Invoice PDF','Invoices'].contains(op)?'24 months':moneyReports.contains(op)||op=='Payments'?'This month':'Today');
    final date=a['from']==null?period:'${a["from"]} – ${a["to"]??db.dt}';
    var result=db.report(op,dest,period,member:id,role:r,search:a['search']??'',invoice:numOf(a['invoice']),from:a['from'],to:a['to']);
    if(op=='Pass'||op=='Profiles'&&id>0){
      final m=db.members[id];ensure(m!=null&&db.visible(m,r,dest),'Choose a valid member ID.');
      result=ClubReport(op,db.label(m!),['${branches[m["branch"]]} · ${db.status(m)}','${m["plan"]} · Valid through ${m["expires"]}','Trainer · ${db.trainerName(m)}',if(op!='Pass')...['Mobile · ${m["phone"]}','Emergency · ${m["emergency"]??"—"}',[if(db.can(r,'Dues'))'AED ${m["due"]} due','${m["pt"]} PT sessions left'].join(' · '),'Joined ${m["joined"]}']]);
    }
    previous.value={...a,'branch':dest,'period':period,'pdf':false};
    final pass = op == 'Pass' ? id : 0;
    final pdf = a['pdf'] == true || op == 'Invoice PDF';
    latest.value = (report: result, branch: dest, date: date, pass: pass);
    output.value = '$op · ${result.summary}';
    reply.value = [output.value, ...result.lines.take(2)].join('\n');
    addTurn(db.gymName, reply.value);
    if (voice) {
      if (pdf) await save(result, dest, date, pass: pass);
      if (!currentVoice(sessionId)) return;
      phase.value = VoicePhase.ready;
      unawaited(read(reply.value));
    } else {
      await reportPage(result, dest, date, pdf, pass: pass);
    }
  }

  Future<void> ask(Attachment? audio, {int? voiceId}) async {
    final words = input.text.trim();
    if (audio == null && words.isEmpty) return;
    final proposal = draft.value;
    if (audio == null && proposal != null) {
      final answer = clubDecision(words);
      ensure(answer != Decision.unclear, 'Confirm or cancel only.');
      addTurn('You', words);
      await decide(answer == Decision.confirm);
      return;
    }
    if (audio==null && !ref.read(workspaceProvider).flag('chat',true)) {
      final local=catalog.keys.where((op)=>op.toLowerCase()==words.toLowerCase()).firstOrNull;
      ensure(local!=null,'Choose a report by name, or enable AI answers in preferences.');
      addTurn('You',words);
      input.clear();
      await execute({'op':local});
      return;
    }
    final data = await ref.read(gymBrain).plan(words, audio, previous.value, b, db.dt, lang.value, decision: proposal != null);
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true ||
        (voiceId != null && !currentVoice(voiceId)) || !identical(proposal, draft.value)) return;
    input.clear();
    transcript.value = audio == null ? words : data['transcript']?.toString() ?? '';
    addTurn('You', transcript.value);
    if (proposal != null) {
      await decide(data['op'] == 'Confirm');
      return;
    }
    await execute(data, voice: audio != null);
  }
  Future<void> finishRecording() async {
    final capture = owner.value, id = session.value;
    if (phase.value != VoicePhase.listening || capture == null) return;
    stopInputMeter();
    phase.value = VoicePhase.processing;
    mic.value = false;
    try {
      final audio = await device.sessionMic.finish(capture);
      if (!currentVoice(id)) return;
      await ask(audio, voiceId: id);
      if (currentVoice(id) && phase.value == VoicePhase.processing && !speech.value) phase.value = VoicePhase.ready;
    } catch (e) {
      if (currentVoice(id)) voiceFailure(e);
    } finally {
      if (identical(capture, owner.value)) owner.value = null;
    }
  }
  Future<void> record() async {
    if (!voiceEnabled) return;
    if (phase.value == VoicePhase.listening) { await finishRecording(); return; }
    if (!{VoicePhase.ready, VoicePhase.failed}.contains(phase.value)) return;
    if (!fullVoice.value) {
      fullVoice.value = true;
      session.value++;
      FocusScope.of(context).unfocus();
    }
    final id = session.value, capture = Object();
    phase.value = VoicePhase.opening;
    seconds.value = 0;
    voiceError.value = '';
    try {
      if ((await ref.read(geminiKeysProvider).read() ?? '').isEmpty) {
        if (!currentVoice(id)) return;
        await showDialog<void>(context: context, builder: (_) => const GeminiDialog());
        if (!currentVoice(id)) return;
        if ((await ref.read(geminiKeysProvider).read() ?? '').isEmpty) {
          if (currentVoice(id)) voiceFailure('Connect your Gemini key to start voice.');
          return;
        }
      }
      if (!currentVoice(id)) return;
      utterance.value++;
      await speaker.stop();
      if (!currentVoice(id)) return;
      owner.value = capture;
      await device.sessionMic.start(capture);
      if (!currentVoice(id)) { await device.sessionMic.discard(capture); return; }
      mic.value = true;
      phase.value = VoicePhase.listening;
      volume.value = 0;
      final pause = SpeechPauseDetector();
      final elapsed = Stopwatch()..start();
      try {
        meter.value = device.levels.listen((power) {
          if (!currentVoice(id) || !identical(capture, owner.value) || phase.value != VoicePhase.listening) return;
          volume.value = power;
          if (pause.add(power, elapsed.elapsed)) unawaited(finishRecording());
        }, onError: (Object _) {});
      } catch (_) {
        // Capture and manual send remain available on devices without metering.
      }
      timer.value = Timer.periodic(const Duration(seconds: 1), (tick) {
        if (!currentVoice(id)) { tick.cancel(); return; }
        seconds.value = tick.tick;
        if (tick.tick >= 30) unawaited(finishRecording());
      });
    } catch (e) {
      if (identical(capture, owner.value)) owner.value = null;
      await device.sessionMic.discard(capture).catchError((Object _) {});
      if (currentVoice(id)) voiceFailure(e);
    }
  }
  startNext.value=record;
  Future<void> discardRecording() async {
    final capture = owner.value, id = session.value;
    if (capture == null || phase.value != VoicePhase.listening) return;
    stopInputMeter();
    mic.value = false;
    phase.value = VoicePhase.opening;
    owner.value = null;
    try {
      await device.sessionMic.discard(capture);
      if (currentVoice(id)) phase.value = VoicePhase.ready;
    } catch (e) { if (currentVoice(id)) voiceFailure(e); }
  }
  Future<void> decideInVoice(bool confirm) async {
    if (busy.value || !{VoicePhase.ready, VoicePhase.speaking, VoicePhase.failed}.contains(phase.value)) return;
    final id = session.value;
    interrupt();
    voiceError.value = '';
    phase.value = VoicePhase.processing;
    try { await decide(confirm); }
    catch (e) { if (currentVoice(id)) voiceFailure(e); }
  }
  Future<void> form(String op,[int? member])async{
    if(op=='Members'){tab.value=1;return;}
    final spec=writes[op]??catalog[op]!;
    final fields=spec.split(' ').where((k)=>k!='').toList();
    if(!writes.containsKey(op)&&fields.isEmpty&&member==null&&['Profiles'].contains(op))fields.add('member');
    final report=catalog.containsKey(op);
    final preset=<String,dynamic>{'op':op,'branch':b,if(member!=null)'member':member,if(r=='Member')'member':105};
    if(report&&fields.every((f)=>preset[f]!=null)&&['Pass','Profiles','Inside now','Products','Classes','Trainers','Staff','Low stock','Dues','Members','Expiry','Frozen','Expired','Bookings','Waitlist','Churn risk','Briefing'].contains(op)){await execute(preset);return;}
    final dest=useBranchFor(db,b,member);
    final draftFields=<String,dynamic>{...preset,'branch':dest};
    final options=<String,List<String>>{'method':['Desk','QR','RFID','Biometric'],'destination':branches.skip(1).toList(),'audience':['All','Absent','Birthday','Renewal','Dues'],'plan':['Basic','Plus','Family'],'period':periods};
    final defaultPeriod=['Monthly trend','Invoices','Invoice PDF','Forecast','Attendance forecast'].contains(op)?'24 months':moneyReports.contains(op)?'This month':'Today';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,title:Text(op),content:SizedBox(width:370,child:col([
     if(!report&&b==0&&dest==0)DropdownButtonFormField<int>(decoration:const InputDecoration(labelText:'Branch'),items:[for(int i=1;i<branches.length;i++)DropdownMenuItem(value:i,child:Text(branches[i]))],onChanged:(v)=>draftFields['branch']=v)
     else Text(branches[dest]),
     if(member!=null)Text(db.label(db.members[member]!)),
     for(final k in [...fields,if(report)'period'])if(!draftFields.containsKey(k))
      if(options.containsKey(k))DropdownButtonFormField<String>(decoration:InputDecoration(labelText:k),value:draftFields[k]=k=='period'?defaultPeriod:options[k]!.first,items:[for(final v in options[k]!)DropdownMenuItem(value:v,child:Text(v))],onChanged:(v)=>draftFields[k]=v)
      else TextFormField(decoration:InputDecoration(labelText:switch(k){'date'=>'Date (YYYY-MM-DD)','time'=>'Time (HH:mm)','amount'=>'Amount in AED','member'||'staff'||'class'||'trainer'||'invoice'||'product'=>'$k ID',_=>k}),onChanged:(v)=>draftFields[k]=v),
     gap(12),small('Review the details before saving.'),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(report?'View report':'Review'))]));
    if(ok==true&&context.mounted)await execute(draftFields);
  }
  void launch(String op,[int? id])=>guard(()=>form(op,id));
  Widget task(String op,[int? id])=>ActionChip(label:Text(op),avatar:Icon(writes.containsKey(op)?Icons.edit_outlined:Icons.arrow_outward_rounded,size:16),onPressed:()=>launch(op,id));
  Widget group(String k)=>Wrap(spacing:7,runSpacing:7,children:[for(final op in clubSections[k]!.split('|'))if(db.can(r,op))task(op)]);
  void profile(RowData m){
    final id=m['id'] as int;
    showModalBottomSheet<void>(context:context,isScrollControlled:true,backgroundColor:surface,builder:(ctx)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:col([
     text(db.label(m),size:21,bold:true),gap(8),text('${branches[m["branch"]]} · ${m["plan"]} · ${db.status(m)}'),gap(6),text('${m["phone"]} · ${db.trainerName(m)}'),text('Until ${m["expires"]}${db.can(r,'Dues')?' · AED ${m["due"]} due':''}'),gap(),
     Center(child:QrImageView(backgroundColor:white,data:'${db.tenantId}-$id-${m["expires"]}',size:145)),gap(),
     Wrap(spacing:7,runSpacing:7,children:[for(final op in ['Pass','Profiles','Attendance','Check in','Check out','Record payment','Renew','Freeze','Unfreeze','Assign trainer','Edit name','Edit phone','Transfer','Add photo','Add document','Book class','Record progress','Opt in','Opt out','Draft reminder'])if(db.can(r,op))ActionChip(label:Text(op),onPressed:(){Navigator.pop(ctx);launch(op,id);})]),
     for(final v in db.records.where((v)=>v['kind']=='Documents'&&v['member']==id))TextButton(onPressed:()=>guard(()async{await device.saveFile(Attachment(v['file'],v['file'].toString().endsWith('.pdf')?'application/pdf':'image/jpeg',base64Decode(v['data'])));}),child:Text('Download ${v["file"]}')),
    ]))));
  }
  useEffect((){
    final monitor=Timer.periodic(const Duration(seconds:20),(_)async{
     if(!context.mounted||fullVoice.value||busy.value||mic.value||draft.value!=null||ModalRoute.of(context)?.isCurrent!=true)return;
     final controller=ref.read(clubProvider.notifier);
     final stamp=controller.clock();
     if(clubDate(stamp)!=db.dt){clear();ref.invalidate(clubProvider);return;}
     final time=hh(stamp.hour*60+stamp.minute);
     if(r!='Owner')return;
     for(int j=1;j<branches.length;j++){
      if(time.compareTo(db.checkout[j])>=0&&db.occupied(j)>0){
       await guard(()=>controller.commit({'op':'Close open visits','branch':j,'clock':time},'Owner',db));
       return;
      }
     }
     if(time==db.brief[b]&&lastBrief.value!=db.dt+time){
       lastBrief.value=db.dt+time;
       final note=db.report('Briefing',b,'Today').summary;
       say(note);await read(note);
     }
    });
    return monitor.cancel;
  },[db,b,r,lang.value,speech.value]);
  final selected=useMemoized(()=>db.members.values.where((m)=>db.visible(m,r,b)).toList(),[db,b,r]);
  const memberFilters = [
    ('Members', 'All members'), ('Inside now', 'Inside now'), ('Expiry', 'Renew in 7 days'),
    ('Dues', 'Fees due'), ('Frozen', 'Frozen'),
  ];
  final found=useMemoized((){
    final search=filter.value;
    final exactId=search.startsWith('#')?int.tryParse(search.substring(1)):null;
    return selected.where((m){
      final inQueue=switch(memberQueue.value){
        'Inside now'=>db.visits[m['id']]?['out']==''&&(b==0||db.visits[m['id']]?['branch']==b),
        'Expiry'=>db.expiring(m),
        'Dues'=>db.can(r,'Dues')&&numOf(m['due'])>0,
        'Frozen'=>db.can(r,'Frozen')&&db.status(m)=='Frozen',
        _=>true,
      };
      if(!inQueue||search.isEmpty)return inQueue;
      if(exactId!=null)return m['id']==exactId;
      return '${db.label(m)} ${m["phone"]} ${db.trainerName(m)}'.toLowerCase().contains(search);
    }).toList(growable:false);
  },[selected,memberQueue.value,filter.value]);
  final open=draft.value;
  if (fullVoice.value) {
    final report = latest.value;
    final details = open?.entries.where((e) => !{'op','data','branch','review'}.contains(e.key)).map((e) => '${e.key} · ${e.value}').join('\n');
    return PopScope(canPop: false, onPopInvokedWithResult: (popped, _) { if (!popped) endSession(); },
      child: ValueListenableBuilder<double>(valueListenable: volume,
        builder: (_, power, __) => VoiceSessionView(
          title: '${db.gymName} · ${branches[b]}', phase: phase.value, seconds: seconds.value,
          level: power, transcript: transcript.value, reply: reply.value, error: voiceError.value,
          review: open == null ? null : (title: '${open['op']}', reference: output.value, details: details ?? ''),
          handsFree:handsFree.value,onToggleHandsFree:()=>handsFree.value=!handsFree.value,
          speakReplies: speech.value, onClose: endSession, onMic: record, onDiscard: discardRecording,
          onInterrupt: interrupt, onToggleSpeaker: () {
            speech.value = !speech.value;
            if (!speech.value && reading.value) interrupt();
          },
          onConfirm: () => decideInVoice(true), onCancelReview: () => decideInVoice(false),
          onReport: report == null ? null : () {
            interrupt();
            unawaited(guard(() => reportPage(report.report,report.branch,report.date,false,pass:report.pass)));
          },
        ),
      ));
  }
  final due=selected.fold<int>(0,(v,m)=>v+numOf(m['due']));
  final renew=selected.where(db.expiring).length;
  final inside=r=='Owner'||r=='Reception'?db.occupied(b):selected.where((v)=>db.visits[v['id']]?['out']=='').length;
  final locked=busy.value||mic.value||open!=null;
  Widget stat(String label,String value,String op,IconData iconData)=>Expanded(child:InkWell(onTap:()=>launch(op),child:panel(col([Icon(iconData,color:accentColor),gap(8),text(value,size:20,bold:true),text(label,size:12)],center:true))));
  Widget short(String op)=>ListTile(contentPadding:EdgeInsets.zero,title:text(op,bold:true),trailing:Icon(Icons.arrow_forward_ios_rounded,size:14,color:fg),onTap:()=>launch(op));
  final tiles=<Widget>[
    if(tab.value==0)...[
      Text('Dashboard',style:editorial(30,color:fg)),gap(12),
      if(ref.watch(connectionProvider)?.remote==true)actionRow('Member operations',()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>MemberAdmin(ref.read(connectionProvider)!))),sub:'Scan passes, reply to members and review receipts',iconData:Icons.qr_code_scanner),
      text(db.demo?'PULSE FITNESS   /   SAMPLE GYM':db.gymName.toUpperCase(),size:11,bold:true,color:accentColor),gap(8),
      Row(children:[stat('Active members','${selected.where((m)=>db.status(m)=='Active').length}','Members',Icons.people_outlined),wide(8),stat('Inside now','$inside','Inside now',Icons.login_rounded)]),gap(8),
      Row(children:[stat('Expiring in 7d','$renew','Expiry',Icons.calendar_month_outlined),if(r!='Trainer')...[wide(8),stat('Due · AED','$due','Dues',Icons.wallet_outlined)]]),gap(12),
      text('${selected.length} members',size:13,color:accentColor),
      button('Ask about your gym',(){tab.value=2;if(voiceEnabled)unawaited(record());},icon:voiceEnabled?'Mic':'MessageCircle',light:true),
      if(r=='Owner')Builder(builder:(_){
       final trend=db.report('Monthly trend',b,'6 months');
       final bars=trend.chart;final peak=bars.fold<int>(1,(a,v)=>math.max(a,v));
       return panel(col([text('Revenue · last 6 months',bold:true),gap(12),if(bars.isEmpty)text('No collections recorded.',size:13)else SizedBox(height:88,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[for(final v in bars)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Container(height:4+78*v/peak,decoration:BoxDecoration(color:gold,borderRadius:BorderRadius.circular(4)))))]))]));
      }),gap(8),
      heading('Quick actions'),Wrap(spacing:7,runSpacing:7,children:[for(final op in ['Add member','Check in','Check out','Record payment','Classes','Pass','Comparison','Briefing'])if(db.can(r,op))task(op)]),
      if(r=='Owner')...[heading('Branch overview'),panel(col([for(int j=1;j<branches.length;j++)if(b==0||b==j)...[
       between(text(branches[j],bold:true),text('${db.occupied(j)} / ${db.capacity[j]}')),gap(8),LinearProgressIndicator(value:(db.occupied(j)/db.capacity[j]).clamp(0.0,1.0),minHeight:7,borderRadius:BorderRadius.circular(8)),gap(12),
       text('Briefing ${db.brief[j]} · Close ${db.checkout[j]} · VAT ${db.vat[j]}%',size:12),gap()
      ]]))],
      heading('Explore'),panel(col([for(final op in ['Check-ins','Check-outs','Peak hours','Monthly trend','Churn risk','Low stock','Trainer performance','Progress'])if(db.can(r,op))short(op)]))
    ]else if(tab.value==1)...[
      if(db.can(r,'Add member'))button('Add member',()=>launch('Add member'),icon:'Plus'),gap(10),
      TextField(
        controller:query,
        decoration:InputDecoration(
          prefixIcon:const Icon(Icons.search),labelText:'Find a member',hintText:'Name, phone, trainer or member ID',
          suffixIcon:filter.value.isEmpty?null:IconButton(
            tooltip:'Clear member search',icon:const Icon(Icons.clear),
            onPressed:(){query.clear();filter.value='';},
          ),
        ),
        onChanged:(v)=>filter.value=v.trim().toLowerCase(),
      ),
      gap(10),Wrap(spacing:6,runSpacing:4,children:[
        for(final choice in memberFilters)if(db.can(r,choice.$1))
          ChoiceChip(label:Text(choice.$2),selected:memberQueue.value==choice.$1,
            onSelected:(_)=>memberQueue.value=choice.$1),
      ]),
      heading('${found.length} ${found.length==1?'member':'members'}'),
      if(found.isEmpty)panel(col([
        text('No members match this view.',bold:true),
        if(filter.value.isNotEmpty||memberQueue.value!='Members')
          Align(alignment:Alignment.centerLeft,child:TextButton(
            onPressed:resetMemberSearch,child:const Text('Clear search and filters'),
          )),
      ])),
    ]else if(tab.value==2)...[
      if (open == null) ...[
        panel(col([Row(children:[Icon(Icons.graphic_eq_rounded,color:accentColor),wide(8),Expanded(child:text('Gym voice',bold:true,size:22))]),gap(8),
          text('Ask about ${branches[b].toLowerCase()}, or review a change before saving.'),gap(14),
          if (voiceEnabled) button('Tap to speak',record,icon:'Mic') else text('Voice is off in AI preferences. Type a question below.',size:13) ])),
      ] else ...[
        heading('Review change'),panel(col([text(output.value,bold:true),gap(9),for(final e in open.entries.where((v)=>!['op','data','branch','review'].contains(v.key)))text('${e.key}   ·   ${e.value}')])),gap(),
        Row(children:[Expanded(child:button('Cancel',()=>guard(()=>decide(false)),light:true)),wide(),Expanded(child:button('Confirm',()=>guard(()=>decide(true))))]),
        if (voiceEnabled) action('Speak confirmation', record),
      ],
      gap(12),TextField(controller:input,onSubmitted:(_)=>guard(()=>ask(null)),decoration:InputDecoration(hintText:open==null?'Ask or give a command':'Confirm or cancel',suffixIcon:IconButton(tooltip:'Send',onPressed:()=>guard(()=>ask(null)),icon:const Icon(Icons.arrow_upward_rounded)))),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:text('Read answers aloud'),value:speech.value,onChanged:(v){speech.value=v;if(!v)interrupt();}),
      if (open==null && history.value.isNotEmpty)...[
        heading('Conversation'),
        for (final turn in history.value) Padding(padding:const EdgeInsets.only(bottom:8),child:panel(col([text(turn.who,color:accentColor,bold:true,size:12),gap(4),text(turn.words)]))),
      ] else if (open==null)...[heading('Try a question'),for(final line in ['Who is inside now?','Which memberships expire this week?','Show this month’s collections'])ListTile(contentPadding:EdgeInsets.zero,title:text(line),trailing:Icon(Icons.north_west,color:accentColor),onTap:()=>input.text=line)],
      if (voiceEnabled) text('Audio goes to Gemini after you pause, tap send, or reach 30 seconds.',size:12),
    ]else if(tab.value==3)...[heading('Finance · AED'),group('Money'),heading('Products & inventory'),group('Store')]
    else ...[
      heading('Preferences'),panel(col([
       SwitchListTile(contentPadding:EdgeInsets.zero,title:text('Dark mode'),value:dk,onChanged:(v)=>nightMode.value=v),
       DropdownButtonFormField<String>(value:lang.value,decoration:const InputDecoration(labelText:'Voice & navigation'),items:[for(final v in localeNav.keys)DropdownMenuItem(value:v,child:Text(v))],onChanged:(v)=>lang.value=v!),
       if(db.demo)DropdownButtonFormField<String>(value:r,decoration:const InputDecoration(labelText:'Preview role · sample only'),items:[for(final v in roles)DropdownMenuItem(value:v,child:Text(v))],onChanged:(v){clear();role.value=v!;branch.value=v=='Owner'?0:1;tab.value=0;}),
       if(onSwitch!=null)ListTile(leading:const Icon(Icons.swap_horiz),title:const Text('Switch gym'),onTap:onSwitch),
       if(db.demo)text('Trainer #1 · Member #105. Role previews are for demonstrations.',size:12)
      ])),
      for(final k in clubSections.keys)if(clubSections[k]!.split('|').any((op)=>db.can(r,op)))...[heading(k),group(k)]
    ],
    if(db.demo&&tab.value!=1)...[gap(20),text('Demo · 24 calendar months · Changes reset daily. QR, RFID and biometric labels simulate attendance. WhatsApp and online payments are drafts only.',size:12),gap(18)]
  ];
  final theme=ThemeData(useMaterial3:true,fontFamily:'IronSans',brightness:dk?Brightness.dark:Brightness.light,colorSchemeSeed:db.demo?gold:brand);
  return Theme(data:theme,child:Directionality(textDirection:lang.value=='العربية'?ui.TextDirection.rtl:ui.TextDirection.ltr,child:Scaffold(backgroundColor:bg,
   appBar:AppBar(backgroundColor:bg,foregroundColor:fg,title:DropdownButtonHideUnderline(child:DropdownButton<int>(value:b,items:[for(int i=0;i<branches.length;i++)if(r=='Owner'||i==b)DropdownMenuItem(value:i,child:text(branches[i],bold:true,size:17))],onChanged:locked||r!='Owner'?null:(v){clear();branch.value=v!;})),actions:[if(ref.watch(connectionProvider)?.remote==true)IconButton(tooltip:'Refresh gym',onPressed:locked?null:()=>ref.invalidate(clubProvider),icon:const Icon(Icons.refresh)),IconButton(tooltip:'Gemini key',onPressed:locked?null:()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()),icon:const Icon(Icons.key_rounded))]),
   body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:690),child:Column(children:[
    if(busy.value)const LinearProgressIndicator(),
    Expanded(child:AbsorbPointer(absorbing:busy.value,child:ListView.builder(key:ValueKey(tab.value),padding:const EdgeInsets.fromLTRB(17,6,17,28),itemCount:tiles.length+(tab.value==1?found.length:0),itemBuilder:(_,i){
     if(i<tiles.length)return tiles[i];
     final m=found[i-tiles.length];
     return Card(color:surface,elevation:0,child:ListTile(onTap:()=>profile(m),leading:CircleAvatar(backgroundColor:lavender,backgroundImage:m['photo']==null?null:MemoryImage(base64Decode(m['photo'])),child:m['photo']==null?Text(m['name'][0],style:const TextStyle(color:purple)):null),title:text(db.label(m),bold:true),subtitle:text([
       branches[m['branch']],db.status(m),if(db.can(r,'Dues'))'AED ${m["due"]} due',
     ].join(' · '),size:12),trailing:const Icon(Icons.chevron_right)));
    })))
   ])))),
   bottomNavigationBar:NavigationBar(selectedIndex:tab.value,onDestinationSelected:locked?null:(i){tab.value=i;},destinations:[for(int j=0;j<5;j++)NavigationDestination(icon:Icon([Icons.home_outlined,Icons.people_outline,Icons.mic_none_rounded,Icons.account_balance_wallet_outlined,Icons.grid_view_rounded][j]),label:nav[j])])
  )));
 }
}
int useBranchFor(Club c,int b,int? id)=>b==0&&id!=null?numOf(c.members[id]?['branch']):b;
