part of 'app.dart';

class AccountPage extends HookConsumerWidget {
  final int page;const AccountPage(this.page);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider),c=ref.read(workspaceProvider.notifier);
    final name=useTextEditingController(text:w.value('name')),confirmation=useTextEditingController();
    useListenable(confirmation);
    final plan=w.value('plan','Free');
    final brief=choiceProvider('briefTime|${w.value("briefTime","08:00")}');
    final time=ref.watch(brief);
    final selected=ref.watch(selectedPlan);
    final prices=page==47?ref.watch(pricesProvider).asData?.value:null;
    final display=w.value('name').isEmpty?'My workspace':w.value('name');
    final avatar=CircleAvatar(radius:29,backgroundColor:lavender,child:txt(display.characters.take(2).toString().toUpperCase(),bold:true,color:purple,size:18));
    void store(bool restore)=>run(ref,()async{
      final service=ref.read(plansProvider);
      final value=restore?await service.restore():await service.purchase(selected);
      await c.prefs({'plan':value});say('Active plan: $value');go(48);
    });
    void configure()=>showDialog<void>(context:context,barrierDismissible:false,builder:(_)=>const GeminiDialog());
    if(page==40)return frame([top('Settings'),press(card(Row(children:[avatar,wide(),Expanded(child:col([txt(display,size:17,bold:true),small(w.value('email','On this device'))])),icon('ChevronRight',18)])),()=>go(41)),
      gap(),banner([txt('Explore Premium',bold:true,size:18,color:white),gap(5),txt('More space for voice and files',size:13,color:white),gap(10),txt('View plans   ↗',color:white,bold:true)],size:120,tap:()=>go(47)),
      head('Preferences'),rows([item('Globe','Language',w.value('language','English'),()=>go(5,true)),
        item('Bell','Notifications','Morning brief and reminders',()=>go(42),color:peach),
        item('LockKeyhole','Privacy and security','AI access, app lock and data',()=>go(43),color:mint),
        item('ChartPie','Plan and usage','$plan plan',()=>go(48),color:sky),
        item('KeyRound','Gemini API key','Connect directly to Google',configure)]),gap(),action('Back to home',()=>go(9))]);
    if(page==41)return frame([top('Your profile'),gap(10),Center(child:avatar),label('Full name'),field(name,'Name',prefix:'User'),label('Email'),
      rows([item('Mail',w.value('email','Add verified email'),'Verify by email code',()=>go(3))]),label('Time zone'),card(txt(DateTime.now().timeZoneName)),
      label('Date format'),card(txt(DateFormat('d MMMM yyyy').format(DateTime.now())))],
      bottom:col([button('Save changes',()=>run(ref,()async{await c.prefs({'name':name.text.trim()});back();})),action('Cancel',()=>back())]));
    if(page==42)return frame([top('Notifications'),title('When to notify you'),label('Daily summary'),
      rows([toggle(ref,'brief','Sun','Morning brief',w.flag('brief'),subtitle:'Your day at a glance',color:peach),
        item('Clock','Delivery time',time,()async{
          final v=time.split(':');
          final r=await showTimePicker(context:context,initialTime:TimeOfDay(hour:int.parse(v[0]),minute:int.parse(v[1])));
          if(r!=null&&context.mounted)ref.read(brief.notifier).state='${r.hour.toString().padLeft(2,"0")}:${r.minute.toString().padLeft(2,"0")}';
        },color:sky)]),label('Reminders'),rows([toggle(ref,'alerts','Bell','Task alerts',w.flag('alerts',true)),
        toggle(ref,'vibration','Vibrate','Vibration on Android',w.flag('vibration',true)),
        toggle(ref,'hide','EyeOff','Hide note previews',w.flag('hide',true),subtitle:'Show a generic notification.',color:mint)]),gap(),
        hint('Notification delivery depends on device permissions and battery settings.')],
        bottom:button('Save settings',()=>run(ref,()async{
          await c.prefs({'briefTime':time,for(final k in ['brief','alerts','vibration','hide'])k:checked(ref,k,w.flag(k,k!='brief'))},alarms:true);back();
        })));
    if(page==43)return frame([top('Privacy and security'),title('Your data'),gap(12),desc('Manage what AI can read and who can open your memories.'),label('Access'),
      rows([item('Fingerprint','App lock',w.flag('lock')?'Enabled':'Device authentication',()=>go(44),color:mint),
        item('Sparkles','AI preferences','Choose what can be processed',()=>go(6,true))]),label('Device data'),
      rows([item('Download','Export memories','Request a copy of your data',()=>go(45)),
        item('Trash2','Delete local workspace','Remove notes, files and profile',()=>go(46),color:peach)]),
      gap(),hint('Your notes and original files are encrypted on this device. Deleting the app may make them unrecoverable.')],
      bottom:button('Back to settings',()=>back(40),light:true,icon:'Settings'));
    if(page==44)return frame([top('App lock'),gap(38),Center(child:icon('Fingerprint',94,purple)),gap(23),title('Keep notes private',center:true),gap(11),
      desc('Use biometrics or your device passcode on app launch.',center:true),gap(26),rows([toggle(ref,'lock','LockKeyhole','Require unlock',w.flag('lock'))]),
      gap(),hint('Your device verifies your identity. The app does not store biometric data.','ShieldCheck')],
      bottom:button('Save lock settings',()=>run(ref,()async{
        final on=checked(ref,'lock',w.flag('lock'));
        if(!await ref.read(deviceProvider).verify())throw Exception('Authentication cancelled.');
        await c.prefs({'lock':on});back();
      })));
    if(page==45)return frame([top(''),title('Export memories'),gap(12),desc('Choose what to include in your JSON file. Verify your identity before saving.'),gap(),
      rows([toggle(ref,'exNotes','Notebook','Notes and reminders',true,subtitle:'Text, dates and collections'),
        toggle(ref,'exFiles','FileText','Original attachments',true,subtitle:'Images, recordings and PDFs',color:sky),
        toggle(ref,'exChat','MessagesSquare','AI conversations',false,subtitle:'Your questions and replies',color:mint)]),
      gap(20),hint('Exported JSON is unencrypted. Store it somewhere only you can access.','LockKeyhole')],
      bottom:col([button('Verify and export',()=>run(ref,()async{
        if(!await ref.read(deviceProvider).verify())return;
        final done=await c.export(notes:checked(ref,'exNotes',true),files:checked(ref,'exFiles',true),chats:checked(ref,'exChat',false));
        say(done?'Export saved':'Export cancelled');
      }),icon:'Download'),action('Cancel',()=>back())]));
    if(page==46)return Material(child:Stack(children:[
      frame([top('Account'),title('Delete account'),gap(12),desc('Review what will be removed before continuing.'),gap(),
        rows([item('Layers','Saved memories','Notes, original files and reminders',null),item('MessageCircle','Chat history','Questions and answers',null,color:sky)])]),
      Positioned.fill(child:press(const ColoredBox(color:Color(0x7119142f)),()=>back())),
      Align(alignment:Alignment.bottomCenter,child:Container(padding:const EdgeInsets.fromLTRB(23,13,23,24),
        decoration:const BoxDecoration(color:white,borderRadius:BorderRadius.vertical(top:Radius.circular(30))),
        child:SafeArea(top:false,child:SingleChildScrollView(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(context).bottom),child:col([
          Center(child:Container(width:44,height:5,decoration:BoxDecoration(color:line,borderRadius:BorderRadius.circular(6)))),gap(20),
          Align(alignment:Alignment.centerLeft,child:tile('TriangleAlert',peach)),gap(),txt('Delete local workspace?',bold:true,size:22),gap(9),
          desc('This removes local notes, files and profile data. It does not cancel subscriptions or remove an external email identity.'),
          action('Export a copy first',()=>go(45)),field(confirmation,'Type DELETE to confirm'),gap(18),
          button('Delete permanently',confirmation.text!='DELETE'?null:()=>run(ref,()async{
            if(!await ref.read(deviceProvider).verify())return;
            await c.erase();ref.invalidate(storeProvider);ref.invalidate(searchProvider);ref.invalidate(filterProvider);go(1);
          }),icon:'Trash2',danger:true),gap(10),button('Keep my workspace',()=>back(),light:true)
        ])))))
    ]));
    if(page==47)return frame([top('Choose a plan',right:circle('ChartPie',()=>go(48))),
      banner([txt('Remember more\nwith Premium',color:white,bold:true,size:23),gap(12),txt(prices==null?'Example prices · India':'Monthly plans',size:13,color:white)],size:135),gap(),
      for(final x in [('Free','₹0','30 memories and 3 screenshot scans per month.'),('Premium','₹199','500 memories, 50 screenshot scans and advanced reminders.'),('Pro','₹399','2,000 memories, 200 screenshot scans and advanced reminders.')])...[
        press(card(col([Row(children:[tick(selected==x.$1),wide(),Expanded(child:txt(x.$1,size:17,bold:true)),txt('${prices?[x.$1.toLowerCase()]??x.$2} / month',bold:true,size:13)]),
          gap(8),small(x.$3)]),border:selected==x.$1?purple:line,color:selected==x.$1?const Color(0xfff4f1ff):white),
          ()=>ref.read(selectedPlan.notifier).state=x.$1),gap(10)],
      small(prices==null?'Store unavailable. These plans are a preview.':'Renews monthly until cancelled in your app store.')],
      bottom:col([button(selected=='Free'?'Continue on current plan':'Continue with $selected',selected=='Free'?()=>back():prices?[selected.toLowerCase()]==null?null:()=>store(false),icon:'ArrowRight'),
        action('Restore purchases',()=>store(true))]));
    final now=DateTime.now();
    final month=w.notes.where((m)=>m.created.month==now.month&&m.created.year==now.year);
    final limit=plan=='Pro'?2000:plan=='Premium'?500:30;
    Widget meter(String text,int value,int max)=>col([between(txt(text,bold:true),small('$value / $max')),gap(10),
      ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:math.min(1.0,value/max),minHeight:7,color:purple,backgroundColor:lavender)),gap(16)]);
    return frame([top('Plan and usage'),banner([tag('CURRENT PLAN'),gap(12),txt(plan,color:white,bold:true,size:24),gap(6),txt(DateFormat('MMMM yyyy').format(now),color:white,size:13)],size:148),
      head('This month'),card(col([meter('Memories saved',month.length,limit),meter('Images saved',month.where((m)=>m.type=='Image').length,limit~/10),
        between(txt('Saved conversations',bold:true),small('${w.answers.length}'))])),gap(),rows([item('Sparkles','Compare plans','Premium and Pro',()=>go(47)),
        item('RefreshCw','Restore purchases','Check your app store account',()=>store(true),color:sky)]),gap(),small('Counts reflect locally saved content. Plan limits are illustrative.')],
      bottom:button('View plans',()=>go(47),icon:'ArrowUpRight'));
  }
}


class GeminiDialog extends HookConsumerWidget {
  const GeminiDialog({super.key});
  @override Widget build(BuildContext context,WidgetRef ref){
    final key=useTextEditingController();
    final keys=ref.watch(geminiKeysProvider);
    final busy=useState(false);
    final error=useState('');
    final saved=useFuture(useMemoized(()=>keys.read().then((k)=>k?.isNotEmpty??false),[keys]));
    Future<void> update(bool remove)async{
      if(busy.value)return;
      busy.value=true;
      error.value='';
      try{
        if(remove){await keys.remove();}else{await keys.save(key.text);}
        if(!context.mounted)return;
        key.clear();
        busy.value=false;
        Navigator.of(context).pop();
        say(remove?'Gemini key removed':'Gemini connected');
      }catch(e){
        if(context.mounted){
          busy.value=false;
          error.value=e.toString().startsWith('Exception: ')?e.toString().substring(11):'Cannot access secure storage.';
        }
      }
    }
    return PopScope(canPop:!busy.value,child:AlertDialog(
      scrollable:true,title:const Text('Gemini API key'),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(saved.data==true)const Text('A key is saved on this device.'),
        const Text('Use your Google AI Studio key. The connection test sends a short prompt without your notes. AI requests go directly to Google and may use paid quota.'),
        const SizedBox(height:14),
        TextField(controller:key,obscureText:true,autocorrect:false,enableSuggestions:false,
          enableIMEPersonalizedLearning:false,enabled:!busy.value,
          decoration:InputDecoration(labelText:saved.data==true?'Replacement API key':'API key',border:const OutlineInputBorder())),
        if(busy.value)const LinearProgressIndicator(),
        if(error.value.isNotEmpty)Text(error.value,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ]),actions:[
        if(saved.data==true)TextButton(onPressed:busy.value?null:()=>update(true),child:const Text('Remove key')),
        TextButton(onPressed:busy.value?null:()=>Navigator.of(context).pop(),child:const Text('Cancel')),
        FilledButton(onPressed:busy.value?null:()=>update(false),child:const Text('Test & save')),
      ]));
  }
}
