Widget screen(int id,[Object? data])=>switch(id){
 49=>GymChat(sector:data as Sector),50=>gymDetails(data),_=>const BusinessHome()
};
final bootProvider=FutureProvider<void>((_)=>loadDb());
class WebApp extends ConsumerWidget{
 const WebApp({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
  final init=ref.watch(bootProvider);
  return MaterialApp(title:'Bilvok AI Voice',navigatorKey:router,scaffoldMessengerKey:messenger,debugShowCheckedModeBanner:false,
   theme:ThemeData(useMaterial3:true,fontFamily:'BrainSans',fontFamilyFallback:const ['Malayalam'],colorScheme:ColorScheme.fromSeed(seedColor:purple),scaffoldBackgroundColor:paper),
   builder:(context,child)=>Stack(children:[
    if(child!=null)child,
    if(ref.watch(jobProvider))const Positioned.fill(child:ColoredBox(color:Color(0x33000000),child:Center(child:CircularProgressIndicator())))
   ]),
   home:init.when(data:(_)=>const BusinessHome(),loading:()=>const Scaffold(body:Center(child:CircularProgressIndicator())),error:(e,st)=>Scaffold(body:Center(child:TextButton(onPressed:()=>ref.invalidate(bootProvider),child:Text('Unable to load sample records. Tap to retry. $e'))))));
 }
}
class GeminiDialog extends HookConsumerWidget{
 const GeminiDialog({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final input=useTextEditingController();
   final busy=useState(false),error=useState('');
   final store=ref.read(geminiKeysProvider);
   Future<void> connect()async{
     busy.value=true;
     try{
       await store.save(input.text);
       if(context.mounted){Navigator.pop(context);say('Gemini connected');}
     }catch(e){if(context.mounted){error.value=e.toString().replaceFirst('Exception: ','');busy.value=false;}}
   }
   return AlertDialog(scrollable:true,title:const Text('Gemini voice'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
     if(store.token!=null)const Text('Connected for this session.'),
     const Text('Use a Google AI Studio key for voice and AI questions. The key lives in this tab until reload. Audio and requests go to Google and may use paid quota. Use sample data only.'),
     gap(),TextField(controller:input,autocorrect:false,enableSuggestions:false,obscureText:true,decoration:const InputDecoration(labelText:'Gemini API key')),
     if(error.value.isNotEmpty)txt(error.value,color:red),
     gap(),small('You can explore all seven businesses and try sample reports without a key.')
   ]),actions:[
     if(store.token!=null)TextButton(onPressed:busy.value?null:(){store.remove();Navigator.pop(context);},child:const Text('Disconnect')),
     TextButton(onPressed:busy.value?null:()=>Navigator.pop(context),child:const Text('Close')),
     FilledButton(onPressed:busy.value?null:connect,child:Text(busy.value?'Connecting…':'Test & save'))
   ]);
 }
}
