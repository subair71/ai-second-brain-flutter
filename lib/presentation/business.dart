part of 'app.dart';

class BusinessHome extends StatelessWidget{
 const BusinessHome({super.key});
 @override Widget build(BuildContext context)=>frame([
   between(Row(children:[tile('AudioLines',lavender),wide(9),txt('Bilvok AI',bold:true,size:21)]),circle('KeyRound',()=>showDialog<void>(context:context,builder:(_)=>const GeminiDialog()))),
   gap(20),banner([txt('DUBAI   /   DEMO',size:11,spacing:1.6,bold:true,color:white),gap(15),
     txt('Talk to your\nbusiness',size:29,bold:true,color:white),gap(12),txt('7 businesses  /  24 months in Gym',size:13,color:white)],size:170),
   head('Choose a business'),
   for(final s in [Sector.gym,...Sector.values.where((s)=>s!=Sector.gym)])...[
     card(item('',s.title,s==Sector.gym?'3 branches · 1,500 members · 24 months':s.subtitle,(){if(s==Sector.gym){Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const ClubPage()));}else{go(49,s);}},leading:Container(width:44,height:44,
       decoration:BoxDecoration(color:[sky,mint,peach,lavender,mint,sky,pink][s.index],borderRadius:BorderRadius.circular(14)),
       child:Icon([Icons.inventory_2_outlined,Icons.cleaning_services_outlined,Icons.apartment_rounded,Icons.business_center_outlined,Icons.shopping_basket_outlined,Icons.hotel_outlined,Icons.fitness_center_rounded][s.index],color:ink,size:23))),padding:10),gap(10),
     if(s==Sector.gym)...[
       card(item('Layers','Gym Assistant & Desk','Members, expenses, classes, trials, leads and PT · Separate sample records',()=>go(49,Sector.gym),color:mint),padding:10),gap(10)
     ]
   ],
   small('English / മലയാളം  ·  Select a business, then tap the mic. Use the key icon for Gemini voice.'),
   action('Open Second Brain',()=>go(8))
 ]);
}

List<Widget> workSamples(Sector s,void Function(GymRequest) open){
 final examples=switch(s){
   Sector.trading=>[
     WorkQuery(s,Measure.sales,'Monthly sales trend',period:'sixMonths',group:'month'),
     WorkQuery(s,Measure.low,'Which products need restocking?'),
     WorkQuery(s,Measure.dues,'Top 5 unpaid balances',group:'client',order:'desc',limit:5)],
   Sector.cleaning=>[
     WorkQuery(s,Measure.bookings,'Today’s cleaning schedule'),
     WorkQuery(s,Measure.absent,'Who is absent today?'),
     WorkQuery(s,Measure.completed,'Completed jobs by cleaner',period:'lastMonth',group:'person',order:'desc')],
   Sector.consultancy=>[
     WorkQuery(s,Measure.pending,'Which cases are pending?'),
     WorkQuery(s,Measure.hours,'Hours by consultant',group:'person',period:'month'),
     WorkQuery(s,Measure.prospects,'Lead pipeline this month')],
   Sector.grocery=>[
     WorkQuery(s,Measure.expiry,'What expires within a week?'),
     WorkQuery(s,Measure.low,'Which items are low on stock?'),
     WorkQuery(s,Measure.units,'Best sellers this month',group:'item',order:'desc',limit:5)],
   Sector.hotel=>[
     WorkQuery(s,Measure.vacant,'Which rooms are available?'),
     WorkQuery(s,Measure.occupancy,'Monthly occupancy',period:'sixMonths',group:'month'),
     WorkQuery(s,Measure.kitchen,'Kitchen orders today',period:'today')],
   _=>[
     WorkQuery(s,Measure.progress,'Progress by site'),
     WorkQuery(s,Measure.workers,'Workers on site today',group:'item'),
     WorkQuery(s,Measure.materials,'Material costs by site',period:'lastMonth',group:'item',order:'desc')]
 };
 return [
   head('Try a question'),rows([for(final q in examples)item('ChartPie',q.words,q.measure.title,()=>open(q))]),
   head('Explore reports'),Wrap(spacing:7,runSpacing:9,children:[for(final m in s.reports.where((m)=>m.flow.isEmpty))chip(m.title,tap:()=>open(WorkQuery(s,m,m.title)))]),
   head('Registers'),Wrap(spacing:7,runSpacing:9,children:[for(final m in s.registers)chip(m.title,tap:()=>openDesk(s,m))]),
   head('Last 12 months'),rows([for(final m in [Measure.sales,Measure.cost,Measure.profit])item('FileText',m.title,'Monthly breakdown',()=>open(WorkQuery(s,m,'${m.title} over 12 months',period:'year',group:'month')))]),
   gap(),small('Revenue is billed sales. Gross profit deducts recorded costs. Collections and balances use invoice dates. Stock and progress show end-of-day values.')
 ];
}
