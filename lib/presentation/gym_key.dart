part of 'gym_app.dart';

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
        if(saved.data==true)const Text('A Gemini key is connected.'),
        const Text('Voice sends your audio to Google Gemini. Spoken translations also send the gym summary. Use your Google AI Studio key to connect.'),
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
