part of 'app.dart';

class EntryPage extends HookConsumerWidget {
  final int page;final Object? data;
  const EntryPage(this.page,[this.data]);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider),c=ref.read(workspaceProvider.notifier);
    final email=useTextEditingController(text:w.value('email')),code=useTextEditingController();
    final language=choiceProvider('language|${w.value("language","English")}');
    final lang=ref.watch(language);
    void finish()=>run(ref,()async{await c.prefs({'started':true});go(w.notes.isEmpty?8:9);});
    switch(page){
      case 1:return frame([gap(32),txt('AI SECOND BRAIN',center:true,bold:true,color:white,spacing:3,size:12),gap(30),orb(332),gap(18),
        accent('A little less\nto ','remember.',dark:true,center:true),gap(14),desc('Save a thought, find a detail or set\na reminder in your own words.',center:true,dark:true)],
        dark:true,bottom:col([button('Get started',()=>go(2),icon:'ArrowRight',light:true),gap(8),action('I already have an account',()=>go(3),color:white)]));
      case 2:return frame([top(''),tag('Getting started'),gap(),accent('Say it once.\nFind it ','later.'),gap(13),desc('Tell Second Brain what you want to keep. You can check the details before saving.'),gap(24),
        banner([txt('Voice note',color:white,bold:true),gap(24),txt('“Send Derick the invoice\ntoday at 11 AM.”',size:18,color:white),gap(15),wave(47)],size:126),
        Center(child:icon('ArrowDown',28,purple)),rows([item('Bell','Send invoice to Derick','Today  ·  11:00 AM',null,color:peach,end:tick(true))])],
        bottom:col([button('Continue with email',()=>go(3),icon:'Mail'),action('Use local mode',()=>go(5))]));
      case 3:return frame([top(''),gap(36),Align(alignment:Alignment.centerLeft,child:tile('Mail')),gap(22),title('Let’s get started'),gap(12),desc('Use your email to sign in. We’ll send you a six-digit code.'),
        label('Email address'),field(email,'Your email',prefix:'AtSign',type:TextInputType.emailAddress),gap(20),
        button('Send code',()=>run(ref,()async{await ref.read(identityProvider).sendCode(email.text.trim());go(4,email.text.trim());}),icon:'ArrowRight'),
        action('Continue on this device',()=>go(5))],bottom:hint('Your memories stay on this device. Email verification does not sync them.','ShieldCheck'));
      case 4:return frame([top(''),gap(32),title('Check your inbox'),gap(15),desc('Enter the six-digit code we sent to'),txt(data?.toString()??'',bold:true),gap(25),
        CodeEntry(code),
        gap(),button('Verify email',()=>run(ref,()async{
          if(code.text.length!=6)throw Exception('Enter six digits.');
          await ref.read(identityProvider).verify(data as String,code.text);await c.prefs({'email':data});go(5);
        })),action('Resend code',()=>run(ref,()async{await ref.read(identityProvider).sendCode(data as String);say('Code sent');})),action('Use another email',()=>back())],
        bottom:hint('Check your spam folder if you can’t find the message.'));
      case 5:return frame([top(''),title('Your languages'),gap(12),desc('Choose your preferred AI language. Voice notes can use another language.'),gap(),
        rows([for(final x in [('English','English'),('മലയാളം','Malayalam'),('हिन्दी','Hindi'),('العربية','Arabic')])
          item('',x.$1,x.$2,()=>ref.read(language.notifier).state=x.$2,end:tick(lang==x.$2))]),
        label('Voice input'),rows([item('AudioLines','Detect automatically','Keep the original transcript',null)])],
        bottom:button(data==true?'Save':'Continue',()=>run(ref,()async{await c.prefs({'language':lang});if(data==true){back();}else{go(6);}})));
      case 6:
        void save(bool off)=>run(ref,()async{
          await c.prefs({for(final k in ['voice','files','chat'])k:!off&&checked(ref,k,w.flag(k,k!='files'))});
          if(data==true){back();}else{go(7);}
        });
        return frame([top(''),title('You decide what\nAI can use'),gap(12),desc('Choose which inputs may be sent to your Gemini service. You can change this later.'),gap(),
          rows([toggle(ref,'voice','AudioLines','Voice transcription',w.flag('voice',true),subtitle:'Send recordings to convert speech to text.'),
            toggle(ref,'files','ScanText','Image and PDF analysis',w.flag('files'),subtitle:'Only files you choose.',color:sky),
            toggle(ref,'chat','Sparkles','Answers from memories',w.flag('chat',true),subtitle:'Process typed text and relevant notes.',color:mint)]),
          gap(),hint('You can type, search and organise memories with all AI features off.','LockKeyhole')],
          bottom:col([button('Save preferences',()=>save(false)),action('Continue without AI',()=>save(true))]));
      case 7:return frame([top(''),title('Allow access\nwhen needed'),gap(12),desc('We’ll ask for permission the first time you use each feature.'),gap(),
        rows([item('Mic','Microphone','Record a thought in your own voice.',null),item('Bell','Notifications','Get alerts for scheduled tasks.',null,color:peach),
          item('Image','Selected photos','Import a screenshot or receipt.',null,color:sky)]),gap(),hint('Change permissions later in your device settings.','Settings2')],
        bottom:col([button('Continue',finish),action('Review privacy settings',()=>go(6,true))]));
      default:return frame([between(Align(alignment:Alignment.centerLeft,child:press(Row(mainAxisSize:MainAxisSize.min,children:[circle('User',()=>go(40)),wide(8),txt('Settings',bold:true,color:purple)]),()=>go(40))),circle('Bell',()=>go(11))),gap(12),gymLink(),gap(16),orb(155),gap(12),title('What would you\nlike to remember?',center:true),gap(14),
        desc('Start with a voice note or type a few words. Your memories will appear here.',center:true),gap(26),button('Record a thought',()=>go(13),icon:'Mic'),gap(12),
        button('Write a note',()=>go(15),icon:'PenLine',light:true)],tab:9);
    }
  }
}

class Dashboard extends ConsumerWidget {
  final int page;
  const Dashboard(this.page);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider),now=DateTime.now();
    final today=w.upcoming.where((t)=>sameDay(t.due,now)).toList();
    final tasks=today.isEmpty?[item('BellPlus','Set a reminder','Choose a date and time',()=>openTask(),color:peach)]:today.map((t)=>taskRow(ref,t)).toList();
    final name=w.value('name').trim();
    final initials=name.isEmpty?'Me':name.characters.take(2).toString().toUpperCase();
    final count='${today.length} reminder${today.length==1?"":"s"}';
    final brief=banner([Row(children:[icon('Sun',19,white),wide(),txt('Morning brief',bold:true,color:white)]),gap(14),
      txt('$count\nfor today',size:23,color:white,bold:true),gap(15),txt('View my day    ↗',color:white,size:14)],tap:()=>go(10),size:178);
    if(page==10)return frame([top(DateFormat('EEE, d MMM').format(now),right:circle('Settings2',()=>go(42))),brief,head('Today’s schedule'),rows(tasks),
      head('Other reminders'),rows([for(final t in w.upcoming.where((t)=>!sameDay(t.due,now)).take(4))taskRow(ref,t),item('Plus','Add a reminder','',()=>openTask())])],
      bottom:button('Ask about my day',()=>go(29),icon:'Sparkles'));
    if(page==11)return frame([top('Notifications',right:circle('Settings',()=>go(42))),title('Inbox'),label('Today'),
      rows([item('Sun','Your morning brief is ready',count,()=>go(10),color:peach),for(final t in today)item('Bell',t.title,clock(t.due),()=>go(38,t))]),
      label('Recent memories'),if(w.notes.isNotEmpty)rows(w.notes.take(4).map(memoryRow).toList())else hint('New memories will appear here.')],
      bottom:button('Back to home',()=>go(9),light:true));
    final home=frame([Row(children:[Tooltip(message:'Settings',child:press(CircleAvatar(radius:22,backgroundColor:lavender,child:txt(initials,bold:true,color:purple)),()=>go(40))),wide(),Expanded(child:col([txt(DateFormat('EEEE, d MMMM').format(now),bold:true),small('${now.timeZoneName}  ·  ${now.year}')])),circle('Bell',()=>go(11))]),
      gap(10),Align(alignment:Alignment.centerRight,child:action('Settings',()=>go(40))),gap(8),accent('Good ${now.hour<12?"morning":now.hour<17?"afternoon":"evening"}${name.isEmpty?"":", "}',name.split(' ').first),gap(15),gymLink(),gap(14),brief,gap(14),
      press(card(Row(children:[icon('Sparkles',20,purple),wide(),Expanded(child:txt('Ask about your memories')),icon('Mic',19)]),padding:15),()=>go(29)),
      head('Up next',action('See all',()=>go(33))),rows(w.upcoming.isEmpty?tasks:[for(final t in w.upcoming.take(2))item('Bell',t.title,stamp(t.due),()=>openTask(t),color:peach)]),
      head('Recent memories',action('View all',()=>go(21))),rows(w.notes.isEmpty?[item('Plus','Add your first memory','Voice, text, screenshot or PDF',()=>go(12))]:w.notes.take(2).map(memoryRow).toList())],tab:9);
    if(page!=12)return home;
    void pick(bool pdf)=>run(ref,()async{final f=await ref.read(deviceProvider).pick(pdf);if(f!=null)go(pdf?19:17,f);});
    return Material(child:Stack(children:[home,Positioned.fill(child:press(const ColoredBox(color:Color(0x7719142f)),()=>back())),
      Align(alignment:Alignment.bottomCenter,child:Container(padding:const EdgeInsets.fromLTRB(22,18,22,30),decoration:const BoxDecoration(color:white,borderRadius:BorderRadius.vertical(top:Radius.circular(30))),
        child:SafeArea(top:false,child:SingleChildScrollView(child:col([between(txt('Add a memory',size:23,bold:true),circle('X',()=>back())),desc('Choose how you’d like to capture it.'),gap(),
          rows([item('Mic','Voice note','Speak in your preferred language',()=>go(13)),item('PenLine','Text note','Write or paste a thought',()=>go(15),color:mint),
            item('Image','Screenshot','Find details in an image',()=>pick(false),color:peach),item('FileText','Document','Summarise a PDF',()=>pick(true),color:sky)])])))))])
    );
  }
}
