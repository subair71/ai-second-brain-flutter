part of 'gym_app.dart';

const gymRoles = [
  ('member', 'Member', Icons.fitness_center, 'Workouts, bookings and voice assistant'),
  ('staff', 'Staff', Icons.badge_outlined, 'Front desk, attendance and class schedule'),
  ('admin', 'Admin', Icons.manage_accounts_outlined, 'Member support and announcements'),
  ('owner', 'Owner', Icons.storefront_outlined, 'Revenue, team access and gym management'),
];

class SampleRolePicker extends StatelessWidget {
  const SampleRolePicker({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(gymDisplayName)),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Text('Explore a workspace', style: editorial(32)),
      gap(8),Text('Sample gym · changes stay on this device.', style:detail()),gap(20),
      for(final role in gymRoles) Padding(
        padding:const EdgeInsets.only(bottom:12),
        child:surfaceCard(ListTile(
          leading:Icon(role.$3, color:wine),
          title:Text(role.$2), subtitle:Text(role.$4),
          trailing:const Icon(Icons.chevron_right),
          onTap:()=>Navigator.pop(context,role.$1),
        ), padding:const EdgeInsets.symmetric(horizontal:4)),
      ),
    ]),
  );
}

class TeamWorkspace extends HookConsumerWidget {
  final MemberPortal model;
  final Future<void> Function() onLogout;
  const TeamWorkspace(this.model, {super.key, required this.onLogout});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state=useState<MemberJson?>(null), error=useState(''), working=useState(false), filter=useState('');
    final code=useTextEditingController();
    final role=gymRoles.firstWhere((r)=>r.$1==model.role);
    final manages=role.$1=='admin'||role.$1=='owner';
    final owner=role.$1=='owner';
    Future<void> load() async {
      try {
        final value=await model.team('desk');
        if(!context.mounted)return;
        if(value['role']!=model.role){await model.refresh();return;}
        state.value=value;error.value='';
      } catch(e){
        if(!context.mounted)return;
        state.value=null;error.value=cleanError(e);
        if(!model.sample) {try{await model.refresh();}catch(_){}}
      }
    }
    useEffect(() {if(!model.sample)load();return null;},[model,role.$1]);
    Future<String?> message(String title,int max) async {
      String value='';
      return showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(title), content:TextField(autofocus:true,maxLength:max,maxLines:3,onChanged:(v)=>value=v.trim()),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){if(value.isNotEmpty)Navigator.pop(ctx,value);},child:const Text('Send'))],
      ));
    }
    Future<void> change(String action,MemberJson args) async {
      if(working.value)return;
      working.value=true;
      try{
        final result=await model.team(action,body:args);
        if(!context.mounted)return;
        if(action=='scan')code.clear();
        say(action=='scan'?"${result['name']} · ${result['status']}":'Saved');
        await load();
      }catch(e){if(context.mounted){say(e);await load();}}
      finally{if(context.mounted)working.value=false;}
    }
    Future<void> fullDesk() async {
      final connection=model.sample?const GymConnection():GymConnection(url:gymServer,token:model.ownerSession);
      ref.read(connectionProvider.notifier).state=connection;
      try{
        await Navigator.push<void>(context,MaterialPageRoute(builder:(c)=>ClubPage(onSwitch:() async{Navigator.pop(c);})));
      }finally{if(context.mounted)ref.read(connectionProvider.notifier).state=null;}
    }
    final data=model.sample ? model.sampleDesk() : state.value;
    final people=(data?['members'] as List? ?? []).cast<Map>();
    return Scaffold(
      appBar:AppBar(title:Text(model.brand['name']??gymDisplayName),actions:[
        IconButton(tooltip:'Refresh',onPressed:working.value?null:load,icon:const Icon(Icons.refresh)),
        IconButton(tooltip:model.sample?'Leave sample':'Sign out',onPressed:()=>memberTry(context,onLogout),icon:const Icon(Icons.logout)),
      ]),
      body:SafeArea(child:Align(alignment:Alignment.topCenter,child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:650),
        child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,32),children:[
          heroPanel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Icon(role.$3,color:gold,size:28),gap(8),Text('${role.$2} dashboard',style:editorial(28,color:white)),
            Text(model.sample?'Sample gym':role.$4,style:detail(14,white)),
          ]),dark:true),gap(14),
          if(working.value||data==null&&error.value.isEmpty)const LinearProgressIndicator(),
          if(error.value.isNotEmpty)Text(error.value),
          if(data!=null)...[
            pairCards([('Check-ins today','${data['checkins']}'),('Inside now','${data['inside']}')]),
            if(manages)...[gap(10),pairCards([('Accounts','${people.length}'),if(owner)('Settled revenue','₹${data['revenue']}') else ('Support tickets','${people.fold<int>(0,(sum,m)=>sum+(m['tickets'] as List).length)}')])],
            eyebrow('Front desk'),
            if(model.sample)
              FilledButton.icon(onPressed:working.value?null:()=>change('scan',{'code':'SAMPLE'}),icon:const Icon(Icons.how_to_reg),label:const Text('Use sample pass'))
            else ...[
              FilledButton.icon(onPressed:working.value?null:() async {
                final value=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>const _ScanPass()));
                if(value!=null&&context.mounted)await change('scan',{'code':value});
              },icon:const Icon(Icons.qr_code_scanner),label:const Text('Scan member QR')),
              gap(8),TextField(controller:code,decoration:InputDecoration(labelText:'Pass code',suffixIcon:IconButton(
                tooltip:'Verify pass',onPressed:working.value?null:(){if(code.text.trim().isNotEmpty)change('scan',{'code':code.text.trim()});},icon:const Icon(Icons.check)))),
            ],
            if(owner)...[gap(10),OutlinedButton.icon(onPressed:fullDesk,icon:const Icon(Icons.business_outlined),label:const Text('Full owner workspace'))],
            if(manages)...[
              eyebrow('Members & support'),
              OutlinedButton.icon(onPressed:working.value?null:() async {
                final text=await message('Announce to all gym members',240);
                if(text!=null&&context.mounted)await change('announce',{'text':text});
              },icon:const Icon(Icons.campaign_outlined),label:const Text('Send announcement')),
              TextField(onChanged:(v)=>filter.value=v.toLowerCase().trim(), decoration:const InputDecoration(labelText:'Find by name or member ID',prefixIcon:Icon(Icons.search))),
              for(final person in people.where((v)=>"${v['name']} ${v['id']}".toLowerCase().contains(filter.value))) surfaceCard(ExpansionTile(
                title:Text(person['name']),subtitle:Text("${person['id']} · ${(person['plan']??'').toString().isEmpty?'No plan':person['plan']}"),
                children:[
                  if(owner)ListTile(title:const Text('Account role'),trailing:person['role']=='owner'?const Text('Owner'):DropdownButton<String>(
                    value:person['role']??'member',items:[for(final r in gymRoles.where((r)=>r.$1!='owner'))DropdownMenuItem(value:r.$1,child:Text(r.$2))],
                    onChanged:working.value?null:(v) async {
                      if(v==null||v==person['role'])return;
                      final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Change account access?'),
                        content:Text("Assign $v access to ${person['name']} (${person['id']})?"),actions:[
                          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
                          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Change role'))]));
                      if(yes==true&&context.mounted)await change('role',{'member':person['id'],'role':v});
                    })),
                  for(final msg in [...person['tickets'],...person['messages']]) ListTile(title:Text(msg['text']),subtitle:Text(msg['from']??'Member')),
                  TextButton(onPressed:working.value?null:() async {final text=await message('Reply to ${person['name']}',2000);
                    if(text!=null&&context.mounted)await change('reply',{'member':person['id'],'text':text});},child:const Text('Reply to member')),
                ]),padding:const EdgeInsets.symmetric(horizontal:8)),
            ],
            eyebrow('Class schedule'),
            for(final slot in data['classes']) ListTile(leading:const Icon(Icons.schedule,color:gold),title:Text(slot['name']),subtitle:Text(slot['coach']),trailing:Text(slot['time'])),
          ],
        ]),
      ))),
    );
  }
}
