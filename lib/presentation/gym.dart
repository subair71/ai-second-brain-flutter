part of 'app.dart';
Widget gymDetails(Object? data){
 final pair=data as (GymReport,bool);
 return GymDetails(pair.$1,pair.$2);
}

Widget gymLink()=>card(item('AudioLines','Gym Assistant','Voice chat  ·  18 demo reports',()=>go(49),color:mint),padding:10);
class GymChat extends HookConsumerWidget{
 const GymChat({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final history=ref.watch(gymChatProvider);
   final speak=ref.watch(gymVoiceProvider);
   final recording=useState(false);
   final active=useRef(false);
   final seconds=useState(0);
   final timer=useRef<Timer?>(null);
   final input=useTextEditingController();
   final device=ref.read(deviceProvider);
   final speaker=ref.read(gymSpeechProvider);
   final w=ref.watch(workspaceProvider);
   useEffect(()=>(){
     timer.value?.cancel();
     if(active.value)unawaited(device.recorder.cancel());
     unawaited(speaker.stop());
   },[]);
   void showReport(GymRequest req,{bool voice=false}){
     final result=ref.read(gymDataProvider).report(req,DateTime.now());
     ref.read(gymChatProvider.notifier).state=[result,...history.take(9)];
     input.clear();
     FocusScope.of(context).unfocus();
     go(50,(result,voice&&speak));
   }
   Future<void> ask(Attachment? audio)async{
     final words=input.text.trim();
     if(audio==null&&words.isEmpty)throw Exception('Type a question or tap the microphone.');
     if(audio==null&&!w.flag('chat',true)){
       final local=localGym(words,history.firstOrNull?.request.topic);
       if(local==null)throw Exception('Choose a report or enable AI answers in preferences.');
       showReport(local);return;
     }
     final request=await ref.read(gymInterpreterProvider).understand(words,audio,history.firstOrNull?.request.topic);
     if(context.mounted)showReport(request,voice:audio!=null);
   }
   Future<void> stop()async{
     timer.value?.cancel();
     active.value=false;recording.value=false;
     final audio=await device.stop();
     if(context.mounted)await ask(audio);
   }
   void mic()=>run(ref,()async{
     if(recording.value){await stop();return;}
     if(!w.flag('voice',true))throw Exception('Enable Voice transcription in AI preferences.');
     if((await ref.read(geminiKeysProvider).read()??'').isEmpty){
       if(context.mounted)await showDialog<void>(context:context,builder:(_)=>const GeminiDialog());
       return;
     }
     if(!context.mounted)return;
     FocusScope.of(context).unfocus();
     await speaker.stop();
     await device.start();
     if(!context.mounted){await device.recorder.cancel();return;}
     active.value=true;recording.value=true;seconds.value=0;
     timer.value=Timer.periodic(const Duration(seconds:1),(tick){
       seconds.value=tick.tick;
       if(tick.tick>=30){tick.cancel();run(ref,stop);}
     });
   });
   void cancel()=>run(ref,()async{
     timer.value?.cancel();active.value=false;recording.value=false;await device.recorder.cancel();
   });
   void choose(GymTopic topic)=>showReport(GymRequest(topic,topic.title));
   return frame([
     if(recording.value)...[gap(32),orb(172),gap(12),wave(),gap(),desc('Speak now. Audio is sent when you stop or after 30 seconds.',center:true)]else...[
     top('Gym Assistant',right:circle('KeyRound',()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()))),
     banner([txt('DEMO GYM   /   20:30',size:11,spacing:1.5,bold:true,color:white),gap(10),
       txt('Ask about today',size:24,color:white,bold:true),gap(8),
       txt('English  ·  മലയാളം',size:14,color:white)],size:144),
     gap(12),small('Fictional data. Voice and AI questions go to Google. Recording sends after 30 seconds. Reports stay on this device.'),
     Row(children:[Expanded(child:txt('Speak voice answers',bold:true)),Switch(value:speak,onChanged:(v)=>ref.read(gymVoiceProvider.notifier).state=v)]),
     if(history.isNotEmpty)...[
       head('Conversation'),for(final r in history)...[
         Align(alignment:Alignment.centerRight,child:card(txt(r.request.words),color:lavender,padding:12)),gap(6),
         press(card(col([txt(r.reply),gap(5),txt('Open report  ↗',color:purple,bold:true,size:13)]),padding:13),()=>go(50,(r,false))),gap(12)]
     ],
     head('Try a question'),rows([
       item('Mic','Who checked in today?','View arrival times',()=>choose(GymTopic.arrivals)),
       item('User','Who checked out?','View departure times',()=>choose(GymTopic.departures)),
       item('FileText','Attendance PDF','Check-ins and check-outs',()=>showReport(const GymRequest(GymTopic.attendance,'Attendance PDF',pdf:true))),
     ]),
     head('All 18 reports'),Wrap(spacing:7,runSpacing:9,children:[for(final t in GymTopic.values)chip(t.title,tap:()=>choose(t))]),
   ]],bottom:recording.value?col([
     txt('Listening  ·  ${seconds.value} / 30 s',center:true,bold:true,color:purple),gap(8),
     button('Stop & send',mic,icon:'Mic'),action('Discard recording',cancel)
   ]):col([
     button('Tap to speak',mic,icon:'Mic'),gap(8),
     Row(children:[Expanded(child:field(input,'Ask about your gym')),wide(8),circle('ArrowUp',()=>run(ref,()=>ask(null)))])
   ]));
 }
}

class GymDetails extends HookConsumerWidget{
 final GymReport report;
 final bool speak;
 const GymDetails(this.report,this.speak,{super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final r=report;
   final speaker=ref.read(gymSpeechProvider);
   final saved=useState(false);
   void export()=>run(ref,()async{
     final device=ref.read(deviceProvider);
     final file=await ref.read(gymPdfProvider)(r);
     if(context.mounted&&await device.saveFile(file)&&context.mounted){
       saved.value=true;say('PDF saved');
     }
   });
   Future<void> read()async{
     try{await speaker.speak(r);}catch(_){if(context.mounted)say('Voice unavailable. Check device speech settings.');}
   }
   useEffect((){
     WidgetsBinding.instance.addPostFrameCallback((_){
       if(!context.mounted)return;
       if(speak)unawaited(read());
       if(r.request.pdf)export();
     });
     return (){unawaited(speaker.stop());};
   },[]);
   return frame([top('Gym report',right:IconButton(tooltip:'Read aloud',onPressed:read,icon:const Icon(Icons.volume_up_rounded))),
     tag('DEMO  ·  ${r.date}  ·  20:30'),gap(14),title(r.request.topic.title),gap(12),
     card(col([txt(r.metric,size:29,bold:true,color:purple),small(r.amount!=null?'Total amount':r.request.topic==GymTopic.peak?'Busiest hour':'Total entries')]),color:lavender),
     gap(14),small(r.request.words),gap(8),txt(r.reply,bold:true),
     head('Details'),rows([for(final e in r.rows)Padding(padding:const EdgeInsets.symmetric(vertical:15),child:Row(children:[
       Expanded(child:txt(e.label,bold:true)),wide(7),Flexible(child:txt(e.value,color:purple,size:14))]))]),
     gap(12),small('Simulated gym records. Times use a 24-hour clock.')
   ],bottom:col([button(saved.value?'Save another PDF':'Save PDF',export,icon:'FileText'),action('Ask another question',()=>back(49))]));
 }
}
