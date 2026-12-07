part of 'app.dart';

class AssistantPage extends HookConsumerWidget {
  final int page;final Object? data;
  const AssistantPage(this.page,[this.data]);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider);
    final note=(data is Memory) ? data as Memory : null;
    final text=useTextEditingController(text:data is String?data as String:'');
    final history=useTextEditingController();useListenable(history);
    void send()=>run(ref,()async{
      if(text.text.trim().isEmpty)throw Exception('Enter a question.');
      try{
        final result=await ref.read(workspaceProvider.notifier).ask(text.text.trim(),note?.id??'');
        go(30,result);
      }catch(e){
        if(e.toString().contains('SocketException')||e is TimeoutException){go(32,text.text);}else{rethrow;}
      }
    });
    final composer=Row(children:[Expanded(child:field(text,'Ask a question…',prefix:'Sparkles')),wide(7),circle('ArrowUp',send)]);
    if(page==32)return frame([top('Ask AI'),gap(38),Center(child:icon('CloudOff',75,purple)),gap(22),title('You’re offline',center:true),gap(12),
      desc('Reconnect and try sending your question again.',center:true),gap(20),card(col([small('Unsent question'),gap(8),txt(text.text,bold:true)])),gap(),
      hint('You can still read and write notes on this device.','HardDrive')],bottom:col([button('Try again',send,icon:'RefreshCw'),gap(10),
      button('Open memories',()=>go(21),light:true,icon:'Layers')]));
    if(page==31)return frame([top('Ask AI',right:circle('Plus',()=>go(29))),title('Conversations'),gap(),
      field(history,'Search conversations',prefix:'Search'),label('Recent'),
      if(w.answers.isEmpty)hint('Your questions and answers will appear here.')else rows([
        for(final a in w.answers.where((a)=>a.question.toLowerCase().contains(history.text.toLowerCase())))item('MessageCircle',a.question,a.text,()=>go(30,a))])],
      bottom:button('New conversation',()=>go(29),icon:'Plus'));
    if(page==30){
      final a=data as Answer? ??w.answers.firstOrNull;
      if(a==null)return frame([top('Ask AI'),hint('Ask a question to see the answer.')]);
      final sources=w.notes.where((m)=>a.sources.contains(m.id)).toList();
      return frame([top('Ask AI',right:circle('History',()=>go(31))),Align(alignment:Alignment.centerRight,child:card(txt(a.question,color:white),color:purple,border:purple)),
        gap(24),Row(children:[tile('Sparkles'),wide(),txt('Second Brain',bold:true)]),gap(),SelectableText(a.text,style:const TextStyle(fontSize:17,height:1.6)),
        head('Sources'),if(sources.isEmpty)hint('No matching source was cited.')else rows(sources.map(memoryRow).toList()),
        gap(),Wrap(spacing:8,children:[chip('Set reminder',tap:()=>openTask()),chip('Copy answer',tap:(){Clipboard.setData(ClipboardData(text:a.text));say('Copied');})])],
        bottom:col([composer,gap(6),small('Check important details against your original notes.')]));
    }
    return frame([top('Ask AI',right:circle('History',()=>go(31))),gymLink(),gap(12),orb(132),accent('What’s on\nyour ','mind?',center:true),gap(11),
      desc(note==null?'Ask a question about your saved notes.':'Only “${note.title}” will be used.',center:true),gap(20),
      rows([for(final x in [('Wallet','Who owes me money?',mint),('Calendar','What’s coming up today?',peach),('FileText','Summarise the proposal',sky)])
        item(x.$1,x.$2,'',()=>text.text=x.$2,color:x.$3)]),gap(13),
      small(note==null?'Sending shares your question and up to 30 matching notes with Gemini.':'Your question and this note will be sent to Gemini.')],bottom:composer,tab:29);
  }
}
