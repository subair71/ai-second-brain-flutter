part of 'app.dart';

class RecorderPage extends HookConsumerWidget {
  const RecorderPage();
  @override Widget build(BuildContext context,WidgetRef ref){
    final mode=ref.watch(recordingProvider);
    final device=ref.read(deviceProvider);
    final elapsed=useRef(0);
    final counter=useRef<Timer?>(null);
    final seconds=ref.watch(choiceProvider('recSecs|0'));
    final active=useRef(false);
    useEffect(()=>(){
      counter.value?.cancel();
      if(active.value)unawaited(device.recorder.cancel());
    },[]);
    Future<void> stop()async{
      counter.value?.cancel();
      final file=await device.stop();active.value=false;
      if(!context.mounted)return;
      ref.read(recordingProvider.notifier).state=0;
      ref.read(choiceProvider('recSecs|0').notifier).state='0';
      go(14,file);
    }
    void start()=>run(ref,()async{
      await device.start();active.value=true;elapsed.value=0;
      if(!context.mounted){await device.recorder.cancel();return;}
      ref.read(recordingProvider.notifier).state=1;
      counter.value=Timer.periodic(const Duration(seconds:1),(timer){
        if(ref.read(recordingProvider)==1)elapsed.value++;
        ref.read(choiceProvider('recSecs|0').notifier).state=elapsed.value.toString();
        if(elapsed.value>=180){timer.cancel();run(ref,stop);}
      });
    });
    return frame([top('Voice note',dark:true,right:circle('Globe',()=>go(5,true),dark:true)),gap(24),
      txt('${mode==0?"READY":mode==1?"RECORDING":"PAUSED"}    ${(int.parse(seconds)~/60).toString().padLeft(2,"0")}:${(int.parse(seconds)%60).toString().padLeft(2,"0")}',
        size:12,color:const Color(0xffffc2ce),center:true,spacing:1.8),gap(8),orb(285),wave(51),gap(27),
      desc('Speak in any supported language.\nReview your recording before sending.',dark:true,center:true)],dark:true,
      bottom:mode==0?button('Start recording',start,icon:'Mic',light:true):col([
        Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[circle('Trash2',()=>back(),dark:true),
          press(const CircleAvatar(radius:38,backgroundColor:purple,child:Icon(Icons.stop_rounded,color:white,size:40)),()=>run(ref,stop)),
          circle(mode==1?'Pause':'Play',()=>run(ref,()async{
            if(mode==1){await device.recorder.pause();}else{await device.recorder.resume();}
            ref.read(recordingProvider.notifier).state=mode==1?2:1;
          }),dark:true)]),gap(12),desc('Stop to review',dark:true,center:true)]));
  }
}

Widget preview(WidgetRef ref,Attachment f){
  if(f.mime.startsWith('image/'))return ClipRRect(borderRadius:BorderRadius.circular(20),
    child:Image.memory(f.bytes,height:240,fit:BoxFit.contain,errorBuilder:(_,__,___)=>hint('Unable to preview this image.')));
  if(f.mime=='application/pdf')return card(col([icon('FileText',56,purple),gap(),txt(f.name,center:true,bold:true),
    gap(6),small('PDF   ·   ${(f.bytes.length/1024).round()} KB'),gap(14),
    button('Save a copy',()=>run(ref,()async{
      final saved=await ref.read(deviceProvider).saveFile(f);if(saved)say('File saved');
    }),light:true,icon:'Download')],center:true),color:lavender);
  return card(Row(children:[circle('Play',()=>run(ref,()=>ref.read(deviceProvider).play(f))),wide(),
    Expanded(child:wave()),wide(),circle('Square',()=>run(ref,()=>ref.read(deviceProvider).player.stop()))]));
}

class ImportPage extends ConsumerWidget {
  final bool pdf;final Object? data;
  const ImportPage(this.pdf,this.data);
  @override Widget build(BuildContext context,WidgetRef ref){
    final f=(data is Attachment) ? data as Attachment : null;
    void pick()=>run(ref,()async{final selected=await ref.read(deviceProvider).pick(pdf);if(selected!=null)go(pdf?19:17,selected);});
    return frame([top(pdf?'Import PDF':'Screenshot'),title(pdf?'Review document':'Check your image'),gap(10),
      desc('Check for private information before sending.'),gap(20),if(f!=null)preview(ref,f),gap(),action('Choose another file',pick),gap(12),
      hint('Only this file will be sent to Gemini. You can also save it on this device without analysis.','ShieldCheck'),
      action('AI preferences',()=>go(6,true))],
      bottom:f==null?button('Select file',pick):col([button(pdf?'Summarise PDF':'Analyse this image',()=>run(ref,()async{
        final j=await ref.read(extractProvider)(ref.read(workspaceProvider),file:f);
        go(pdf?20:18,(f,j));
      }),icon:'Sparkles'),action('Save without analysis',()=>go(pdf?20:18,f))]));
  }
}

class NoteEditor extends HookConsumerWidget {
  final int page;final Object? data;
  const NoteEditor(this.page,this.data);
  @override Widget build(BuildContext context,WidgetRef ref){
    final old=(data is Memory) ? data as Memory : null;
    final prepared=(data is (Attachment,Json)) ? data as (Attachment,Json) : null;
    final f=prepared?.$1??((data is Attachment) ? data as Attachment : null);
    final j=prepared?.$2??<String,dynamic>{};
    final type=old?.type??switch(page){14=>'Voice',18=>'Image',20=>'PDF',_=>'Text'};
    final w=ref.watch(workspaceProvider);
    final prior=old==null?null:w.linked(old.id);
    final name=useTextEditingController(text:old?.title??j['title']??f?.name??'');
    final body=useTextEditingController(text:old?.body??j['body']??'');
    final trans=useTextEditingController(text:old?.translation??j['translation']??'');
    final folder=useTextEditingController(text:old?.folder??j['collection']??(data is String?data as String:'Personal'));
    final tags=useTextEditingController(text:old?.tags??'');
    final due=useTextEditingController(text:prior==null?j['due']??'':iso(prior.due));
    useListenable(due);useListenable(trans);
    final date=DateTime.tryParse(due.text);
    final key='pin${old?.id??page}';
    void analyse()=>run(ref,()async{
      final result=await ref.read(extractProvider)(w,file:f,text:body.text);
      if(!context.mounted)return;
      if(f!=null)body.text=result['body'];
      name.text=result['title'];folder.text=result['collection'];trans.text=result['translation'];
      if(result['due']!='')due.text=result['due'];
    });
    void save()=>run(ref,()async{
      if(body.text.trim().isEmpty&&f==null&&(old?.attachment??'').isEmpty)throw Exception('Write a note first.');
      final id=old?.id??newId();
      final store=ref.read(storeProvider);
      final attachment=f==null?(old?.attachment??''):await store.attach(f);
      final m=Memory(id:id,title:name.text.trim().isEmpty?'Untitled memory':name.text.trim(),created:old?.created??DateTime.now(),
        type:type,body:body.text.trim(),folder:folder.text.trim().isEmpty?'Personal':folder.text.trim(),tags:tags.text.trim(),
        pinned:checked(ref,key,old?.pinned??false),attachment:attachment,translation:trans.text);
      final r=date==null?null:Reminder(id:prior?.id??newId(),title:m.title,note:m.id,due:date,repeat:prior?.repeat??'Never',notify:prior?.notify??true);
      await ref.read(workspaceProvider.notifier).saveNote(m,r);go(16,m);
    });
    return frame([top(switch(page){14=>'Review voice note',18=>'Screenshot details',20=>'Document summary',25=>'Edit memory',_=>'New note'},right:circle('Check',save)),
      if(f!=null)...[preview(ref,f),gap(12)],if(prepared!=null)...[tag('AI suggestion'),gap(10)],
      field(name,'Memory title',prefix:'Type'),gap(12),field(body,page==14?'Transcript or your notes':'What would you like to remember?',lines:f==null?6:4),
      if(trans.text.isNotEmpty)...[label('English translation'),field(trans,'Translation',lines:3)],
      if(prepared==null&&old==null)...[gap(12),button(f==null?'Suggest details with Gemini':'Transcribe with Gemini',analyse,light:true,icon:'Sparkles'),
        action('AI preferences',()=>go(6,true))],
      head('Suggested details'),rows([item('Bell',date==null?'Add reminder':stamp(date),'Choose date and time',()async{
        final d=await showDatePicker(context:context,firstDate:DateTime(2000),lastDate:DateTime(2150),initialDate:date??DateTime.now());
        if(d==null||!context.mounted)return;
        final time=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(date??DateTime.now()));
        if(time!=null&&context.mounted)due.text=iso(DateTime(d.year,d.month,d.day,time.hour,time.minute));
      },color:peach,end:date==null?null:circle('X',()=>due.clear())),
      toggle(ref,key,'Pin','Pin this memory',old?.pinned??false)]),gap(12),field(folder,'Collection',prefix:'Folder'),gap(12),field(tags,'Tags, separated by commas',prefix:'Hash'),
      if(f!=null)...[gap(),hint('Check the name and time before saving.','Sparkles')]],
      bottom:button(date==null?'Save memory':'Save note and reminder',save,icon:'Check'));
  }
}

class SavedPage extends ConsumerWidget {
  final Object? data;const SavedPage(this.data);
  @override Widget build(BuildContext context,WidgetRef ref){
    final m=data as Memory?,r=ref.watch(workspaceProvider).linked(m?.id??'');
    return frame([gap(65),Center(child:CircleAvatar(radius:44,backgroundColor:mint,child:icon('Check',40,Colors.teal))),gap(24),
      title('Memory saved',center:true),gap(12),desc(r==null?'Saved on this device.':'Reminder set for ${stamp(r.due)}.',center:true),gap(28),
      if(m!=null)card(col([memoryRow(m),gap(),txt(m.body,lines:5),if(r!=null)...[gap(),hint(stamp(r.due),'Bell')]])),
      if(r!=null)action('Change reminder',()=>openTask(r))],
      bottom:col([button('Back to home',()=>go(9)),if(m!=null)action('View memory',()=>go(24,m))]));
  }
}

class NoteDetails extends ConsumerWidget {
  final Object? data;const NoteDetails(this.data);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider);
    final m=data is Memory?w.note((data as Memory).id):w.notes.firstOrNull;
    if(m==null)return frame([top('Memory'),hint('This memory is unavailable.')]);
    final r=w.linked(m.id);
    return frame([top('${m.type} memory',right:circle('PenLine',()=>go(25,m))),tag(m.folder),gap(12),title(m.title),gap(8),small(stamp(m.created)),gap(),
      if(m.attachment.isNotEmpty)...[ref.watch(attachmentProvider(m.attachment)).when(data:(f)=>preview(ref,f),loading:()=>const LinearProgressIndicator(),error:(_,__)=>hint('Attachment unavailable.')),gap()],
      card(col([SelectableText(m.body,style:const TextStyle(height:1.65,fontSize:16)),if(m.translation.isNotEmpty)...[label('English translation'),txt(m.translation,bold:true)]])),
      head('Linked reminder'),rows([if(r!=null)taskRow(ref,r)else item('BellPlus','Add reminder','',()=>openTask(Reminder(id:newId(),title:m.title,note:m.id,due:DateTime.now().add(const Duration(hours:1)))))]),
      if(m.tags.isNotEmpty)...[gap(),tag(m.tags)],gap(18),button('Ask about this note',()=>go(29,m),icon:'Sparkles'),
      action('Delete memory',()async{
        final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete this memory?'),
          content:const Text('This also removes linked reminders and answers that cite it.'),actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
        if(confirmed==true&&context.mounted)run(ref,()async{await ref.read(workspaceProvider.notifier).deleteNote(m);go(21);});
      },color:red)]);
  }
}

class LibraryPage extends HookConsumerWidget {
  final int page;final Object? data;
  const LibraryPage(this.page,[this.data]);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider);
    final q=ref.watch(searchProvider),filters=ref.watch(filterProvider);
    final search=useTextEditingController(text:q),newFolder=useTextEditingController();
    final folder=page==23?data?.toString()??'Work':filters['folder']??'All';
    final folders={'Work','Personal','Money','Travel','Ideas','Archive',...w.notes.map((m)=>m.folder),
      ...List<String>.from(w.settings['folders']??[])};
    final type=filters['type']??'All';
    final matches=w.notes.where((m)=>(folder=='All'||m.folder==folder)&&(type=='All'||type==m.type)&&
      (page!=26||m.searchable.contains(q.toLowerCase()))&&(!(filters['pinned']??false)||m.pinned)&&
      (!(filters['week']??false)||DateTime.now().difference(m.created).inDays<7)).toList();
    matches.sort((a,b)=>a.pinned==b.pinned?b.created.compareTo(a.created):a.pinned?-1:1);
    void filter(String key,Object value)=>ref.read(filterProvider.notifier).state={...filters,key:value};
    final types=Wrap(spacing:7,runSpacing:7,children:[for(final x in ['All','Voice','Text','Image','PDF'])chip(x,active:type==x,tap:()=>filter('type',x))]);
    final children=matches.isEmpty?[gap(34),Center(child:tile('SearchX')),gap(),txt('No matching memories',size:22,bold:true,center:true),gap(12),
      desc('Try another phrase or clear your filters.',center:true),gap(),button('Clear filters',(){
        ref.read(filterProvider.notifier).state={};ref.read(searchProvider.notifier).state='';search.clear();if(page==28)go(26);
      },light:true),action('Add a new memory',()=>go(12))]:[rows(matches.map(memoryRow).toList())];
    if(page==27)return frame([top('Filter memories'),label('Memory type'),types,label('Date added'),
      rows([for(final x in [false,true])item('',x?'Last 7 days':'Any time','',()=>filter('week',x),end:tick((filters['week']??false)==x))]),
      label('Collection'),Wrap(spacing:7,runSpacing:7,children:[for(final x in ['All',...folders])chip(x,active:x==folder,tap:()=>filter('folder',x))]),gap(),
      rows([item('Pin','Pinned only','',()=>filter('pinned',!(filters['pinned']??false)),end:tick(filters['pinned']??false))])],
      bottom:col([button('Show results',()=>back(26)),action('Reset filters',()=>ref.read(filterProvider.notifier).state={})]));
    if(page==26||page==28)return frame([top('Search',right:circle('SlidersHorizontal',()=>go(27))),
      field(search,'Search memories',prefix:'Search',changed:(v)=>ref.read(searchProvider.notifier).state=v),
      gap(),types,head('${matches.length} matches'),...children,if(page==26&&matches.isEmpty)action('Review search options',()=>go(28)),gap(),banner([txt('Ask a question',bold:true,color:white),gap(10),
      txt('Search your notes\nwith Gemini   ↗',color:white)],size:122,tap:()=>go(29))]);
    if(page==23)return frame([top('Collections',right:circle('Search',()=>go(26))),
      banner([Align(alignment:Alignment.centerLeft,child:tile('BriefcaseBusiness')),gap(),txt(folder,color:white,bold:true,size:24),small('${matches.length} memories')]),
      head('Recently added',action('Filter',()=>go(27))),...children],bottom:button('Add to $folder',()=>go(15,folder),icon:'Plus'));
    return frame([between(title('Memories'),circle('Search',()=>go(26))),gap(),
      tabs('All memories','Collections',page==22,()=>go(21),()=>go(22)),gap(18),
      if(page==22)...[
        LayoutBuilder(builder:(context,box)=>Wrap(spacing:12,runSpacing:12,children:[
          for(final entry in folders.indexed)SizedBox(width:(box.maxWidth-12)/2,child:press(card(col([
            Align(alignment:Alignment.centerLeft,child:tile(['BriefcaseBusiness','House','Wallet','Plane','Lightbulb','Archive'][entry.$1%6],
              [lavender,peach,mint,sky,pink][entry.$1%5])),gap(),txt(entry.$2,bold:true,size:17,lines:1),
            small('${w.notes.where((n)=>n.folder==entry.$2).length} memories')])),()=>go(23,entry.$2))) ])),
        gap(),button('New collection',()async{
          final name=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('New collection'),
            content:field(newFolder,'Name'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,newFolder.text.trim()),child:const Text('Create'))]));
          if(name!=null&&name.isNotEmpty&&context.mounted)run(ref,()=>ref.read(workspaceProvider.notifier).prefs({'folders':[...folders,name]}));
        },light:true,icon:'FolderPlus')
      ]else...[types,head('Recent memories',circle('SlidersHorizontal',()=>go(27))),...children]],tab:21);
  }
}
