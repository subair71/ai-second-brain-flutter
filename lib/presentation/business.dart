part of 'app.dart';

class BusinessHome extends StatelessWidget{
 const BusinessHome({super.key});
 @override Widget build(BuildContext context)=>const GymEntry();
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
