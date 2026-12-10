Widget screen(int id,[Object? data])=>switch(id){
 49=>BusinessRoute(data as Sector),50=>gymDetails(data),_=>const BusinessHome()
};
final bootProvider=FutureProvider<void>((_)=>loadDb());
class WebApp extends ConsumerWidget{
 const WebApp({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   ref.read(bootProvider);
  return MaterialApp(title:'Bilvok AI Voice',navigatorKey:router,scaffoldMessengerKey:messenger,debugShowCheckedModeBanner:false,
   theme:ThemeData(useMaterial3:true,fontFamily:'BrainSans',fontFamilyFallback:const ['Malayalam'],colorScheme:ColorScheme.fromSeed(seedColor:purple),scaffoldBackgroundColor:paper),
   builder:(context,child)=>Stack(children:[
    if(child!=null)child,
    Consumer(builder:(_,scope,child)=>scope.watch(jobProvider)?const Positioned.fill(child:ModalBarrier(dismissible:false,color:Color(0x22000000))):const SizedBox.shrink()),
    Consumer(builder:(_,scope,child)=>scope.watch(jobProvider)?const Center(child:CircularProgressIndicator()):const SizedBox.shrink())
   ]),
   home:const BusinessHome());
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

final sectorReady=FutureProvider.family<void,Sector>((ref,s)async{
 var active=true;
 ref.onDispose(()=>active=false);
 final desk=ref.watch(deskProvider(s));
 await ref.watch(bootProvider.future);
 await prepareSector(desk,DateTime.now(),()=>active);
});

class BusinessRoute extends ConsumerWidget{
 final Sector sector;
 const BusinessRoute(this.sector,{super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final status=ref.watch(sectorReady(sector));
   return status.when(
     data:(_)=>GymChat(sector:sector),
     loading:()=>frame([top(sector.title),gap(32),const LinearProgressIndicator(),gap(),small('Preparing sample records…')]),
     error:(e,_)=>frame([top(sector.title),small('Unable to open sample records. Saved changes have been kept.'),gap(),button('Try again',(){
       if(ref.read(bootProvider).hasError)ref.invalidate(bootProvider);
       ref.invalidate(sectorReady(sector));
     })]));
 }
}
