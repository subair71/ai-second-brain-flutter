part of 'gym_app.dart';

final unlockLocalOwnerProvider = Provider<Future<bool> Function()>((ref) => () =>
    LocalAuthentication().authenticate(localizedReason:'Unlock the owner records on this device.'));

class GymEntry extends HookConsumerWidget{
 const GymEntry({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){
   final loading=useState(true),opened=useState(false),mode=useState(''),error=useState('');
   final gym=useTextEditingController(),locations=useTextEditingController(text:'Main');
   final host=useTextEditingController(text:const String.fromEnvironment('GYM_SERVER')),key=useTextEditingController();
   final color=useState(0xffb3945e);
   useEffect((){
     Future<void> restore()async{
       try{
         final saved=await SavedGym.read();
         if(context.mounted && saved!=null && saved.remote){host.text=saved.url;}
       }catch(_){if(context.mounted)error.value='Could not restore the saved gym connection.';}
       if(context.mounted)loading.value=false;
     }
     restore();return null;
   },[]);
   Future<void> open(String choice)async{
     if(loading.value)return;
     loading.value=true;error.value='';
     try{
       GymConnection value;
       if(choice=='local'||choice=='resume'){
         ensure(await ref.read(unlockLocalOwnerProvider)(),'Device authentication is required for local owner records.');
       }
       if(choice=='local'){
         final id=DateTime.now().microsecondsSinceEpoch.toRadixString(36);
         value=GymConnection(local:GymBrand(id,gym.text.trim(),locations.text.split(',').map((s)=>s.trim()).toList(),color.value));
       }else if(choice=='shared'){
         value=GymConnection(url:host.text.trim(),token:key.text.trim());
         await value.fetch();
       }else{value=const GymConnection();}
       if(choice=='local'){
         const vault=SavedGym.vault;
         await vault.write(key:'bilvok-local-gym',value:jsonEncode(value.toJson()));
       }
       if(choice=='resume'){
         final saved=await SavedGym.vault.read(key:'bilvok-local-gym');
         ensure(saved!=null,'Create a gym on this device first.');
         value=GymConnection.fromJson(jsonDecode(saved!));
       }
       await SavedGym.save(value);
       if(context.mounted){ref.read(connectionProvider.notifier).state=value;opened.value=true;key.clear();}
     }catch(e){if(context.mounted)error.value=cleanError(e);}
     finally{if(context.mounted)loading.value=false;}
   }
   Future<void> switchGym()async{
     await SavedGym.forget();
     if(context.mounted){opened.value=false;mode.value='';ref.read(connectionProvider.notifier).state=null;}
   }
   if(loading.value)return const Scaffold(body:Center(child:CircularProgressIndicator()));
   if(opened.value)return ClubPage(onSwitch:switchGym);
   return Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     const Align(alignment:Alignment.centerLeft,child:Icon(Icons.fitness_center,size:46,color:Color(0xffb3945e))),gap(24),
     Text(mode.value=='shared'?'Connect to your gym':mode.value=='local'?'Set up your gym':gymDisplayName,style:Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight:FontWeight.w600)),gap(12),
     if(mode.value=='')...[
       const Text('Manage members, attendance and fees from your gym dashboard.'),gap(24),
       FilledButton.icon(onPressed:()=>mode.value='shared',icon:const Icon(Icons.business),label:const Text('Connect to a shared gym')),
       OutlinedButton(onPressed:()async{
         try{final saved=await SavedGym.vault.read(key:'bilvok-local-gym');
         if(!context.mounted)return;
         if(saved!=null){await open('resume');}else{mode.value='local';}}
         catch(e){if(context.mounted)error.value=cleanError(e);}
       },child:const Text('Gym on this device')),
       TextButton(onPressed:()=>open('demo'),child:const Text('Explore the sample gym')),
     ]else ...[
       if(mode.value=='shared')...[
         const Text('Use the server address and owner access key supplied by your gym.'),gap(12),
         TextField(controller:host,keyboardType:TextInputType.url,decoration:const InputDecoration(labelText:'HTTPS server address')),
         TextField(controller:key,obscureText:true,autocorrect:false,enableSuggestions:false,decoration:const InputDecoration(labelText:'Gym access key')),
       ]else ...[
         const Text('Records for this gym are saved on this device.'),gap(12),
         TextField(controller:gym,maxLength:64,decoration:const InputDecoration(labelText:'Gym name')),
         TextField(controller:locations,decoration:const InputDecoration(labelText:'Branches',helperText:'Enter up to three names, separated by commas.')),gap(16),
         const Text('Brand colour'),Wrap(spacing:8,children:[for(final entry in [(0xffb3945e,'Gold'),(0xff474399,'Indigo'),(0xff954626,'Copper')])ChoiceChip(label:Text(entry.$2),selected:color.value==entry.$1,onSelected:(_)=>color.value=entry.$1)]),
       ],gap(20),
       FilledButton(onPressed:()=>open(mode.value),child:Text(mode.value=='shared'?'Connect':'Create gym')),
       TextButton(onPressed:(){mode.value='';error.value='';},child:const Text('Back')),
     ],
     if(error.value.isNotEmpty)Text(error.value,style:TextStyle(color:Theme.of(context).colorScheme.error)),
   ]))))));
 }
}
