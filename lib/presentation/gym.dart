part of 'app.dart';
Widget gymDetails(Object? data){
 final pair=data as (GymReport,bool);
 return GymDetails(pair.$1,pair.$2);
}

Widget gymLink()=>card(item('AudioLines','Bilvok AI','7 businesses · Reports & operations',()=>go(51),color:mint),padding:10);
class GymChat extends ConsumerWidget {
  final Sector sector;
  const GymChat({super.key, required this.sector});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = sector == Sector.gym ? ref.watch(gymBranchProvider) : null;
    return _BusinessChat(key: ValueKey((sector, branch)), sector: sector);
  }
}

class _BusinessChat extends HookConsumerWidget {
  final Sector sector;
  const _BusinessChat({super.key, required this.sector});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = sector == Sector.gym;
    final branch = gym ? ref.watch(gymBranchProvider) : null;
    final chat = branchChatProvider((sector, branch));
    final history = ref.watch(chat);
    final speak = ref.watch(gymVoiceProvider);
    final pending = useState<Review?>(null);
    final notice = useState('');
    final busy = useState(false);
    final lastMember = useState<GymRequest?>(null);
    final input = useTextEditingController();
    final w = ref.watch(workspaceProvider);
    final review = pending.value;
    bool current() => context.mounted && ModalRoute.of(context)?.isCurrent == true;
    useEffect(() => () { pending.value?.cancel(); }, const []);

    void recordReport(GymReport result) {
      lastMember.value = null;
      ref.read(chat.notifier).state = [result, ...ref.read(chat).take(9)];
    }

    void showReport(GymRequest request) {
      try {
        final result = ref.read(sectorData(sector)).report(request, DateTime.now());
        recordReport(result);
        input.clear();
        FocusScope.of(context).unfocus();
        go(50, (result, false));
      } catch (error) {
        say(error);
      }
    }

    void resolved(Review change, bool saved, String message) {
      if (!context.mounted) return;
      notice.value = message;
      if (saved) {
        final memberChange = gym && const {'Check in', 'Check out', 'Renew 30 days',
          'Add member', 'Collect fees', 'Change plan', 'Edit profile'}.contains(change.request.action);
        lastMember.value = memberChange
          ? GymRequest(GymTopic.profile, 'Member', member: change.reference.split(' ').first.substring(1))
          : null;
      }
    }

    void decide(Decision answer) {
      final change = pending.value;
      if (change == null || !current()) return;
      if (answer == Decision.unclear) {
        notice.value = 'Say “confirm” or “cancel” to review this change.';
        return;
      }
      pending.value = null;
      input.clear();
      if (answer == Decision.cancel) {
        change.cancel();
        resolved(change, false, 'Cancelled · No changes made');
        return;
      }
      try {
        change.confirm(DateTime.now());
        resolved(change, true, 'Saved · ${change.title}\n${change.reference}\n${change.details}');
      } catch (error) {
        notice.value = 'Not saved. ${error.toString().replaceFirst("Exception: ", "")}';
      }
    }

    Future<void> ask() async {
      if (busy.value) return;
      final words = input.text.trim();
      if (words.isEmpty) { say('Type a question or tap the microphone.'); return; }
      final previous = lastMember.value ?? history.firstOrNull?.request;
      busy.value = true;
      try {
        if (pending.value != null) { decide(decisionFor(words)); return; }
        if (isWriteCommand(words) && (!w.flag('chat', true) ||
            (await ref.read(geminiKeysProvider).read() ?? '').isEmpty)) {
          if (current()) say('Connect Gemini and enable AI chat to make changes.');
          return;
        }
        if (!current()) return;
        if (!w.flag('chat', true)) {
          final query = gym ? localGym(words, previous) : localWork(sector, words, previous as WorkQuery?);
          if (query == null) throw Exception('Choose a report or enable AI answers in preferences.');
          showReport(query);
          return;
        }
        final request = await ref.read(sectorAI(sector)).understand(words, null, previous);
        if (!current()) return;
        if (request is VoiceChange) {
          final change = ref.read(changeService(sector)).prepare(request, DateTime.now());
          input.clear();
          FocusScope.of(context).unfocus();
          notice.value = '';
          pending.value = change;
        } else {
          notice.value = '';
          showReport(request);
        }
      } catch (error) {
        if (current()) say(error);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> openVoice() async {
      if (busy.value) return;
      FocusScope.of(context).unfocus();
      final change = pending.value;
      pending.value = null;
      final prior = lastMember.value ?? history.firstOrNull?.request;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => GymVoiceConversation(
          sector: sector, branch: branch, previous: prior, initialReview: change,
          onReport: recordReport, onDecision: resolved,
        ),
      ));
    }

   void choose(GymTopic topic){
     if(topic==GymTopic.profile||topic==GymTopic.pass){openDesk(sector);return;}
     showReport(GymRequest(topic,topic.title));
   }
   return frame([
     if(review!=null)...[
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
     if (!gym) banner([txt(sector.company.toUpperCase(),size:11,spacing:1.5,bold:true,color:white),gap(10),
       txt(sector.headline,size:24,color:white,bold:true),gap(8),
       txt('12 months  /  AED',size:14,color:white)],size:144),
     gap(10),card(item('Layers',sector.deskTitle,gym?'Profiles, passes, visits, expenses & events':'Manage today’s records and registers',()=>openDesk(sector),color:mint),padding:10),
     if(gym)...[gap(10), const GymOverview()],
     gap(12),small('Demo only · Audio goes to Gemini when you send, pause after speaking, or reach 30s. Use fictional data. Changes reset daily.'),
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
   ]]],bottom:col([
     button(review==null?'Tap to speak':'Speak confirmation',busy.value?null:openVoice,icon:'Mic'),gap(8),
     if(review!=null)Row(children:[Expanded(child:action('Cancel',()=>decide(Decision.cancel),color:red)),Expanded(child:button('Confirm',()=>decide(Decision.confirm),light:true))])else
     Row(children:[Expanded(child:field(input,'Ask or give a command')),wide(8),IconButton.filled(tooltip:'Send message',onPressed:busy.value?null:ask,icon:const Icon(Icons.arrow_upward_rounded))])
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
   final search=useTextEditingController();
   final needle=useState('');
   final results=useMemoized(
     ()=>needle.value.isEmpty?r.rows:r.rows.where((row)=>
       row.label.toLowerCase().contains(needle.value)||row.value.toLowerCase().contains(needle.value)).toList(),
     [r,needle.value],
   );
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
     head(needle.value.isEmpty?'Details  ·  ${r.rows.length}':'Matches  ·  ${results.length} of ${r.rows.length}'),
     if(r.rows.length>12)...[
       TextField(
         controller:search,
         onChanged:(value)=>needle.value=value.trim().toLowerCase(),
         decoration:InputDecoration(
           labelText:'Search report details',prefixIcon:const Icon(Icons.search_rounded),
           suffixIcon:search.text.isEmpty?null:IconButton(
             tooltip:'Clear report search',icon:const Icon(Icons.clear),
             onPressed:(){search.clear();needle.value='';},
           ),
           border:OutlineInputBorder(borderRadius:BorderRadius.circular(16)),
         ),
       ),
       gap(10),
     ],
     if(results.isEmpty&&needle.value.isNotEmpty)small('No matching details. Try a different name, number or date.'),
     small('Simulated records. Times use a 24-hour clock.'),gap(10),
   ],rowCount:results.length,rowBuilder:(_,i){
     final entry=results[i];
     return Container(
       padding:const EdgeInsets.all(15),
       decoration:const BoxDecoration(color:white,border:Border(bottom:BorderSide(color:line))),
       child:Row(children:[Expanded(child:txt(entry.label,bold:true)),wide(7),Flexible(child:txt(entry.value,color:purple,size:14))]),
     );
   },bottom:col([button(saved.value?'Save another PDF':'Save PDF',export,icon:'FileText'),action('Ask another question',()=>back(49))]));
 }
}
