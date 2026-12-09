part of 'app.dart';
Widget gymDetails(Object? data){
 final pair=data as (GymReport,bool);
 return GymDetails(pair.$1,pair.$2);
}

Widget gymLink()=>card(item('AudioLines','Bilvok AI','7 businesses · Reports & operations',()=>go(51),color:mint),padding:10);
class GymChat extends HookConsumerWidget{
 final Sector sector;
 const GymChat({super.key,required this.sector});
 @override Widget build(BuildContext context,WidgetRef ref){
   final gym=sector==Sector.gym;
   final chat=gymChatProvider(sector);
   final history=ref.watch(chat);
   final speak=ref.watch(gymVoiceProvider);
   final pending=useState<Review?>(null);
   final notice=useState('');
   final busy=useState(false);
   final review=pending.value;
   final lastMember=useState<GymRequest?>(null);
   final prior=lastMember.value??history.firstOrNull?.request;
   final recording=useState(false);
   final active=useRef(false);
   final seconds=useValueNotifier(0);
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
     try{
     final result=ref.read(sectorData(sector)).report(req,DateTime.now());
     lastMember.value=null;
     ref.read(chat.notifier).add(result);
     input.clear();
     FocusScope.of(context).unfocus();
     go(50,(result,voice&&speak));
     }catch(e){say(e);}
   }
   Future<void> announce(String line,bool ml)async{
     if(!speak)return;
     try{await speaker.sayText(line,ml);}catch(_){if(context.mounted)say('Check phone speech settings.');}
   }
   void decide(Decision answer){
     final current=pending.value;
     if(current==null||!context.mounted||ModalRoute.of(context)?.isCurrent!=true)return;
     final ml=current.request.malayalam;
     if(answer==Decision.unclear){
       notice.value='Nothing saved. Say “confirm” or “cancel” only.';
       unawaited(announce(ml?'സ്ഥിരീകരിക്കുക അല്ലെങ്കിൽ റദ്ദാക്കുക എന്ന് പറയൂ.':notice.value,ml));return;
     }
     pending.value=null;
     input.clear();
     if(answer==Decision.cancel){
       current.cancel();notice.value='Cancelled · No changes made';
       unawaited(announce(ml?'റദ്ദാക്കി.':notice.value,ml));return;
     }
     try{
       current.confirm(DateTime.now());
       ref.read(chat.notifier).clear();
       notice.value='Saved · ${current.title}\n${current.reference}\n${current.details}';
       if(gym&&['Check in','Check out','Renew 30 days','Add member','Collect fees','Change plan','Edit profile'].contains(current.request.action)){
         lastMember.value=GymRequest(GymTopic.profile,'Member',member:current.reference.split(' ').first.substring(1));
       }else{lastMember.value=null;}
       unawaited(announce(ml?'മാറ്റം സേവ് ചെയ്തു. ${current.reference}':'Saved. ${current.title}. ${current.reference}',ml));
     }catch(e){notice.value='Not saved. ${e.toString().replaceFirst("Exception: ","")}';say(e);}
   }
   Future<void> ask(Attachment? audio)async{
     if(busy.value)return;
     final words=input.text.trim();
     if(audio==null&&words.isEmpty)throw Exception('Type a question or tap the microphone.');
     busy.value=true;
     try{
       if(pending.value!=null){
         final original=pending.value;
         final answer=audio==null?decisionFor(words):await ref.read(voiceDecision).read(audio);
         if(context.mounted&&identical(pending.value,original))decide(answer);
         return;
       }
       if(audio==null&&isWriteCommand(words)&&(!w.flag('chat',true)||(await ref.read(geminiKeysProvider).read()??'').isEmpty)){
         if(context.mounted)say('Connect Gemini and enable AI chat to make changes.');
         return;
       }
       if(!context.mounted)return;
       if(audio==null&&!w.flag('chat',true)){
         final local=gym?localGym(words,history.firstOrNull?.request):localWork(sector,words,history.firstOrNull?.request as WorkQuery?);
         if(local==null)throw Exception('Choose a report or enable AI answers in preferences.');
         showReport(local);return;
       }
       final request=await ref.read(sectorAI(sector)).understand(words,audio,prior);
       if(!context.mounted||ModalRoute.of(context)?.isCurrent!=true)return;
       if(request is VoiceChange){
         try{
           final proposal=ref.read(changeService(sector)).prepare(request,DateTime.now());
           input.clear();FocusScope.of(context).unfocus();
           notice.value='';pending.value=proposal;
           final prompt=request.malayalam?'സ്ഥിരീകരിക്കുക അല്ലെങ്കിൽ റദ്ദാക്കുക എന്ന് പറയൂ.':'Say confirm or cancel.';
           if(audio!=null)await announce('${proposal.title}. ${proposal.reference}. ${proposal.details}. $prompt',request.malayalam);
         }catch(e){
           notice.value='Not saved · ${e.toString().replaceFirst("Exception: ","")}';
           if(audio!=null)unawaited(announce(notice.value,request.malayalam));
         }
         return;
       }
       notice.value='';showReport(request,voice:audio!=null);
     }finally{if(context.mounted)busy.value=false;}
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
   void choose(GymTopic topic){
     if(topic==GymTopic.profile||topic==GymTopic.pass){openDesk(sector);return;}
     showReport(GymRequest(topic,topic.title));
   }
   return frame([
     if(recording.value)...[if(review!=null)...[head('Confirm or cancel'),small(review.reference),txt(review.details,bold:true)],gap(32),orb(172),gap(12),wave(),gap(),desc('Speak now. Audio is sent when you stop or after 30 seconds.',center:true)]else if(review!=null)...[
       top('Review change',onBack:()=>decide(Decision.cancel)),
       small('${sector.title}  /  Today’s demo  /  Not saved yet'),gap(10),
       card(col([txt(review.title,size:21,bold:true,color:purple),gap(8),txt(review.reference,bold:true),gap(12),txt(review.details)])),
       gap(12),small('You said'),txt(review.request.words),gap(12),
       txt('Say “confirm” or “cancel”',bold:true),small('“സ്ഥിരീകരിക്കുക”  /  “റദ്ദാക്കുക”'),
       if(notice.value.isNotEmpty)...[gap(8),txt(notice.value,color:red)]
     ]else...[
     top(sector==Sector.consultancy?'Consultancy AI':'${sector.title} Assistant',right:circle('KeyRound',()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()))),
     if(busy.value)...[ClipRRect(borderRadius:BorderRadius.circular(4),child:const LinearProgressIndicator(color:purple,backgroundColor:lavender)),gap(10)],
     if(notice.value.isNotEmpty)...[card(txt(notice.value,bold:true),color:notice.value.startsWith('Saved')?mint:peach),gap(10)],
     banner([txt(sector.company.toUpperCase(),size:11,spacing:1.5,bold:true,color:white),gap(10),
       txt(sector.headline,size:24,color:white,bold:true),gap(8),
       txt(gym?'12 months  /  10 trainers':'12 months  /  AED',size:14,color:white)],size:144),
     gap(10),card(item('Layers',sector.deskTitle,gym?'Profiles, passes, visits, expenses & events':'Manage today’s records and registers',()=>openDesk(sector),color:mint),padding:10),
     gap(12),small('Demo only · Audio and queries go to Gemini on stop or after 30s. Use fictional data. Changes reset daily.'),
     Row(children:[Expanded(child:txt('Speak answers',bold:true)),Switch(value:speak,onChanged:(v)=>ref.read(gymVoiceProvider.notifier).state=v)]),
     press(card(col([txt('Try a voice command',color:purple,bold:true),gap(3),txt(sector.example),gap(3),small('Tap to try · Review before saving')]),padding:12),()=>input.text=sector.example),
     if(history.isNotEmpty)...[
       head('Conversation'),for(final r in history)...[
         Align(alignment:Alignment.centerRight,child:card(txt(r.request.words),color:lavender,padding:12)),gap(6),
         press(card(col([txt(r.reply),gap(5),txt('Open report  ↗',color:purple,bold:true,size:13)]),padding:13),()=>go(50,(r,false))),gap(12)]
     ],
     if(!gym)...workSamples(sector,(q)=>showReport(q)) else ...[head('Try a question'),rows([
       item('User','Did #105 visit this week?','Member attendance',()=>showReport(const GymRequest(GymTopic.attendance,'Did #105 visit this week?',member:'105',period:'week'))),
       item('ChartPie','Six-month growth','Monthly signups',()=>showReport(const GymRequest(GymTopic.growth,'Six-month growth',period:'sixMonths',chart:true))),
       item('KeyRound','Member #105','Plan, trainer and balance',()=>showReport(const GymRequest(GymTopic.profile,'Member #105',member:'105'))),
       item('Mic','Who checked in today?','View arrival times',()=>choose(GymTopic.arrivals)),
       item('User','Who checked out?','View departure times',()=>choose(GymTopic.departures)),
       item('FileText','Attendance PDF','Check-ins and check-outs',()=>showReport(const GymRequest(GymTopic.attendance,'Attendance PDF',pdf:true))),
     ]),
     head('Explore the database'),Wrap(spacing:7,runSpacing:9,children:[for(final t in GymTopic.values)chip(t.title,tap:()=>choose(t))]),
   ]]],bottom:recording.value?col([
     ValueListenableBuilder<int>(valueListenable:seconds,builder:(_,n,child)=>txt('Listening  ·  $n / 30 s',center:true,bold:true,color:purple)),gap(8),
     button('Stop & send',mic,icon:'Mic'),action('Discard recording',cancel)
   ]):col([
     button(review==null?'Tap to speak':'Speak confirmation',busy.value?null:mic,icon:'Mic'),gap(8),
     if(review!=null)Row(children:[Expanded(child:action('Cancel',()=>decide(Decision.cancel),color:red)),Expanded(child:button('Confirm',()=>decide(Decision.confirm),light:true))])else
     Row(children:[Expanded(child:field(input,'Ask or give a command')),wide(8),circle('ArrowUp',()=>busy.value?null:run(ref,()=>ask(null)))])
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

   final high=r.bars.fold<int>(1,(a,b)=>math.max(a,b.abs()));
   final useBarChart=r.bars.isNotEmpty&&r.bars.length<=12&&r.bars.every((b)=>b>=0);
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
   return frame([top('${r.business} report',right:IconButton(tooltip:'Read aloud',onPressed:read,icon:const Icon(Icons.volume_up_rounded))),
     small('DEMO  ·  ${r.date}'),gap(14),title(r.heading),gap(12),
     card(col([txt(r.metric,size:r.metric.length>14?21:29,bold:true,color:purple),small(r.caption)]),color:lavender),
     gap(14),small(r.request.words),gap(8),txt(r.reply,bold:true),
     if(r.bars.isNotEmpty)...[head('Breakdown'),card(useBarChart?SizedBox(height:150,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
       for(var i=0;i<r.bars.length;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
         txt('${r.bars[i]}',size:11,bold:true,color:purple,lines:1),gap(4),
         Container(height:math.max(8,90*(r.bars[i]/high)),decoration:BoxDecoration(color:purple,borderRadius:BorderRadius.circular(6))),
         gap(6),txt(r.rows[i].label.length>7?r.rows[i].label.substring(r.rows[i].label.length-5):r.rows[i].label,size:10,color:muted,lines:1,center:true)
       ])))
     ])):col([
       for(var i=0;i<math.min(12,r.bars.length);i++)...[
         between(txt(r.rows[i].label,size:12,bold:true),txt(r.rows[i].value,size:12,color:purple)),gap(4),
         ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:r.bars[i].abs()/high,color:r.bars[i]<0?red:purple,backgroundColor:lavender,minHeight:8)),gap(10)
       ],if(r.bars.length>12)small('First 12 groups shown. See details below.')
     ]))],
     head('Details  ·  ${r.rows.length}'),small('Simulated records. Times use a 24-hour clock.'),gap(10)
   ],rowCount:r.rows.length,rowBuilder:(_,i){
     final e=r.rows[i];
     return Container(padding:const EdgeInsets.all(15),decoration:const BoxDecoration(color:white,border:Border(bottom:BorderSide(color:line))),child:Row(children:[
       Expanded(child:txt(e.label,bold:true)),wide(7),Flexible(child:txt(e.value,color:purple,size:14))]));
   },bottom:col([button(saved.value?'Save another PDF':'Save PDF',export,icon:'FileText'),action('Ask another question',()=>back(49))]));
 }
}
