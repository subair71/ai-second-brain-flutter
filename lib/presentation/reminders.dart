part of 'app.dart';

class AgendaPage extends HookConsumerWidget {
  final int page;final Object? data;
  const AgendaPage(this.page,[this.data]);
  @override Widget build(BuildContext context,WidgetRef ref){
    final w=ref.watch(workspaceProvider),controller=ref.read(workspaceProvider.notifier);
    final today=DateTime.now();
    final day=ref.watch(dayProvider),due=ref.watch(dateProvider),repeat=ref.watch(repeatProvider);
    final t=(data is Reminder) ? data as Reminder : null;
    final name=useTextEditingController(text:t?.title??'');
    final first=day.subtract(Duration(days:day.weekday-1));
    final onDay=w.upcoming.where((r)=>sameDay(r.due,day)).toList();
    final week=Row(children:[for(int i=0;i<7;i++)Expanded(child:Builder(builder:(context){
      final d=first.add(Duration(days:i));final selected=sameDay(d,day);
      return press(Container(padding:const EdgeInsets.symmetric(vertical:11),decoration:BoxDecoration(color:selected?purple:null,borderRadius:BorderRadius.circular(15)),
        child:col([txt(DateFormat('E').format(d).substring(0,2),size:11,color:selected?white:muted),gap(6),txt('${d.day}',bold:true,color:selected?white:ink)],center:true)),
        ()=>ref.read(dayProvider.notifier).state=d);
    }))]);
    Widget calendar(DateTime selected,ValueChanged<DateTime> change)=>card(CalendarDatePicker(initialDate:selected,
      firstDate:DateTime(2000),lastDate:DateTime(2150),onDateChanged:change),padding:0);
    if(page==34)return frame([top('Calendar',right:circle('Plus',()=>openTask())),calendar(day,(d)=>ref.read(dayProvider.notifier).state=d),
      head(DateFormat('EEEE, d MMMM').format(day),action('Today',()=>ref.read(dayProvider.notifier).state=today)),
      if(onDay.isEmpty)hint('No reminders on this date.')else rows(onDay.map((r)=>taskRow(ref,r)).toList())],
      bottom:button('Add reminder',()=>openTask(Reminder(id:newId(),title:'',due:DateTime(day.year,day.month,day.day,11))),icon:'Plus'));
    if(page==35){
      void save()=>run(ref,()async{
        if(name.text.trim().isEmpty)throw Exception('Enter a reminder title.');
        final r=Reminder(id:t?.id??newId(),title:name.text.trim(),note:t?.note??'',due:due,repeat:repeat,notify:checked(ref,'notify',t?.notify??true));
        await controller.saveTask(r);ref.read(dayProvider.notifier).state=due;go(33);
      });
      final linked=w.note(t?.note??'');
      return frame([top('Reminder',right:circle('Check',save)),label('What should we remind you about?'),field(name,'Task name',prefix:'PenLine'),
        label('Schedule'),rows([item('CalendarDays',DateFormat('EEEE, d MMMM').format(due),'Date',()=>go(36)),
          item('Clock',clock(due),due.timeZoneName,()=>go(36),color:sky),item('Repeat',repeat,'Repeat',()=>go(37),color:mint)]),
        if(linked!=null)...[label('Linked memory'),rows([memoryRow(linked)])],gap(),rows([toggle(ref,'notify','Bell','Send a notification',t?.notify??true)]),
        if(t!=null&&w.task(t.id)!=null)action('Delete reminder',()=>run(ref,()async{await controller.deleteTask(t.id);go(33);}),color:red)],
        bottom:button('Save reminder',save,icon:'Check'));
    }
    if(page==36)return frame([top('Date and time'),calendar(due,(d)=>ref.read(dateProvider.notifier).state=DateTime(d.year,d.month,d.day,due.hour,due.minute)),
      label('Time'),press(card(between(txt(clock(due),size:28,bold:true),icon('Clock',25,purple))),()async{
        final time=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(due));
        if(time!=null&&context.mounted)ref.read(dateProvider.notifier).state=DateTime(due.year,due.month,due.day,time.hour,time.minute);
      }),gap(),small('Device time zone  ·  ${due.timeZoneName}')],bottom:button('Set for ${stamp(due)}',()=>back(),icon:'Check'));
    if(page==37)return frame([top(''),title('Repeat reminder'),gap(12),desc('Choose how often this reminder appears.'),gap(),
      rows([for(final v in [('Never','One time only'),('Daily','Every day'),('Weekdays','Monday to Friday'),('Weekly','Every ${DateFormat("EEEE").format(due)}'),('Monthly','On day ${due.day} of each month')])
        item('',v.$1,v.$2,()=>ref.read(repeatProvider.notifier).state=v.$1,end:tick(repeat==v.$1))]),gap(),hint('Mark a reminder done to create its next occurrence.')],
      bottom:button('Apply schedule',()=>back()));
    if(page==38){
      if(t==null)return frame([top('Reminder'),hint('This reminder is no longer available.')]);
      final m=w.note(t.note);
      return frame([gap(43),txt(DateFormat('EEEE, d MMMM').format(t.due).toUpperCase(),spacing:1.8,size:12,color:white,center:true),
        txt(clock(t.due),size:54,color:white,center:true,bold:true),gap(25),orb(207),gap(),title(t.title,center:true,color:white),
        if(m!=null)action('Open original memory  ↗',()=>go(24,m),color:white)],dark:true,
        bottom:col([button('Mark as done',()=>run(ref,()async{if(!t.done)await controller.toggle(t.id);go(39);}),light:true,icon:'Check'),
          gap(10),Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[action('Snooze 10 min',()=>run(ref,()async{
            await controller.saveTask(t.copy(due:DateTime.now().add(const Duration(minutes:10))));go(33);
          }),color:white),action('Reschedule',()=>openTask(t),color:white)])]));
    }
    final completed=w.tasks.where((r)=>r.done).toList();
    final other=w.upcoming.where((r)=>!sameDay(r.due,day)).toList();
    return frame([between(title('Reminders'),circle('CalendarDays',()=>go(34))),gap(),tabs('Upcoming','Completed',page==39,()=>go(33),()=>go(39)),gap(),
      if(page==39)...[banner([txt('${completed.length} tasks\ncompleted',size:23,bold:true,color:white),gap(8),txt('All time',color:white,size:13)],size:132),
        head('Completed'),if(completed.isEmpty)hint('Completed tasks appear here.')else rows(completed.map((r)=>taskRow(ref,r)).toList())]
      else...[week,head(DateFormat('EEEE, d MMM').format(day)),if(onDay.isEmpty)hint('Nothing scheduled for this day.')else rows(onDay.map((r)=>taskRow(ref,r)).toList()),
        if(other.isNotEmpty)...[head('Other dates'),rows(other.map((r)=>taskRow(ref,r)).toList())],gap(),button('New reminder',()=>openTask(),icon:'Plus')]],tab:33);
  }
}
