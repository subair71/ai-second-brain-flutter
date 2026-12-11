import 'dart:math' as math;
typedef RowData=Map<String,dynamic>;
const catalog=<String,String>{"Members": "", "Profiles": "", "Pass": "member", "Documents": "", "Family memberships": "", "Guest passes": "", "Trial passes": "", "Signups": "", "Plans": "", "Expiry": "", "Expired": "", "Frozen": "", "Renewals": "", "Inside now": "", "Check-ins": "", "Check-outs": "", "Attendance": "", "Visit methods": "", "Inactive": "", "Peak hours": "", "Collections": "", "Dues": "", "Payments": "", "Invoices": "", "Invoice PDF": "invoice", "Expenses": "", "Profit": "", "Comparison": "", "Monthly trend": "", "VAT summary": "", "Coupons": "", "Trainers": "", "Trainer shifts": "", "Trainer performance": "", "PT balances": "", "PT sessions": "", "Progress": "", "Staff": "", "Payroll": "", "Commission": "", "Branch permissions": "", "Classes": "", "Bookings": "", "Waitlist": "", "Products": "", "Low stock": "", "Sales": "", "Suppliers": "", "Equipment": "", "Consents": "", "Birthday list": "", "Message drafts": "", "Scheduled reminders": "", "Briefing": "", "Churn risk": "", "Forecast": "", "Business insights": "", "Review alerts": "", "Marketing ideas": "", "Attendance forecast": "", "Renewal leads": "", "Subscriptions": "", "Audit log": ""};
const writes=<String,String>{"Add member": "name phone plan", "Edit name": "member name", "Edit phone": "member phone", "Emergency contact": "member phone", "Set birthday": "member date", "Freeze": "member", "Unfreeze": "member", "Transfer": "member destination", "Change plan": "member plan", "Link family": "member relative", "Guest pass": "name days", "Trial pass": "name days", "Renew": "member months", "Assign trainer": "member trainer", "Enable cross-branch": "member", "Disable cross-branch": "member", "Check in": "member method", "Check out": "member", "Close open visits": "", "Record payment": "member amount", "Add expense": "name amount", "Set VAT": "percent", "Apply coupon": "member coupon", "Add trainer": "name", "Set salary": "staff amount", "Set commission": "trainer percent", "Clock in": "staff", "Clock out": "staff", "Trainer shift": "trainer date time", "PT package": "member quantity amount", "Log PT session": "member", "Record progress": "member note", "Schedule class": "name trainer date time capacity", "Recurring class": "name trainer date time capacity weeks", "Book class": "member class", "Cancel booking": "member class", "Cancel class": "class", "Add product": "name price quantity", "Restock": "product quantity", "Sell": "product quantity", "Change price": "product price", "Add supplier": "name phone", "Maintenance": "name date note", "Create coupon": "name percent", "Opt in": "member", "Opt out": "member", "Draft reminder": "member note", "Draft campaign": "audience note", "Schedule reminder": "member date time note", "Update subscription": "name date amount", "Set permission": "staff permission", "Add staff": "name", "Add document": "member", "Add photo": "member", "Payment request": "member amount", "Add equipment": "name note", "Automatic checkout": "time", "Set capacity": "capacity", "Set absence rule": "days", "Set cancellation window": "hours", "Set opening briefing": "time"};
const demoBranches=['All branches','Marina','Deira','Jumeirah'], branches=demoBranches, roles=['Owner','Reception','Trainer','Member'];
const periods=['Today','Yesterday','This week','This month','Last month','6 months','12 months','24 months'];
const moneyReports=['Collections','Expenses','Profit','VAT summary','Comparison','Monthly trend','Payroll','Commission','Review alerts','Sales','Forecast','Business insights','Briefing','Staff','Audit log','Branch permissions','Subscriptions','Marketing ideas'];
const named=['Asha','Ravi','Neha','Adil','Sara','Nikhil','Hiba','Vivek','Diya','Bilal','Meera','Maya','Deepak','Sameer','Lina','Zain','Noor','Fathima','Anoop','Sana','Riya','Ajay','John','Leena','Zoya'];
const surnames=['Nair','Kumar','Roy','Ali','James','Das','Noor','Raj','Jose','Dev','Mathew','Paul','Shah','Varma','Thomas','Menon','Khan','Rao','George','Joseph'];
const coaches=['Maya','Arjun','Zara','Naveen','Faisal','Reena','Akhil','Mary','Aman','Roshni'];
String clubDate(DateTime t)=>t.toIso8601String().substring(0,10);
DateTime shift(DateTime t,int n)=>DateTime.utc(t.year,t.month+n,math.min(t.day,DateTime.utc(t.year,t.month+n+1,0).day));
String hh(int n)=>'${(n~/60).toString().padLeft(2,"0")}:${(n%60).toString().padLeft(2,"0")}';
int mins(String t)=>int.parse(t.substring(0,2))*60+int.parse(t.substring(3));
void ensure(bool ok,String msg){if(!ok)throw FormatException(msg);}
int numOf(dynamic value)=>int.tryParse('$value'.replaceFirst('#',''))??0;
class ClubReport{
 final String title,summary;
 final List<String> lines;
 final List<int> chart;
 ClubReport(this.title,this.summary,this.lines,[this.chart=const []]);
}
class Club{
 final DateTime now;
 final String gymName,tenantId;
 final List<String> branches;
 final int brandColor;
 bool get demo=>tenantId=='demo';
 final pastVisits=<String,Map<int,RowData>>{};
 Club.empty(this.now,{required this.gymName,required this.tenantId,required this.branches,required this.brandColor});
 late final DateTime today=DateTime.utc(now.year,now.month,now.day),start=DateTime.utc(now.year,now.month-23);
 late final String dt=clubDate(today);
 final members=<int,RowData>{},products=<int,RowData>{},staff=<int,RowData>{},classes=<int,RowData>{},visits=<int,RowData>{};
 final records=<RowData>[],log=<RowData>[],bills=<RowData>[];
 final vat=[0,5,5,5],capacity=[0,150,120,180],absence=[0,14,14,14],window=[0,2,2,2];
 final checkout=['','23:00','23:00','23:00'],brief=['','08:00','08:00','08:00'];
 Club.copy(Club source,this.now):gymName=source.gymName,tenantId=source.tenantId,branches=source.branches,brandColor=source.brandColor{
  pastVisits.addAll(source.pastVisits);
  for(final pair in [(source.members,members),(source.products,products),(source.staff,staff),(source.visits,visits)]){
   for(final e in pair.$1.entries){pair.$2[e.key]=Map<String,dynamic>.of(e.value);}
  }
  if(!demo && dt!=source.dt){
    pastVisits[source.dt]=Map.of(visits);
    visits.clear();
  }
  for(final e in source.classes.entries){
    classes[e.key]={...e.value,'booked':List<int>.from(e.value['booked']),'wait':List<int>.from(e.value['wait'])};
  }
  for(final pair in [(source.vat,vat),(source.absence,absence),(source.capacity,capacity),(source.window,window)]){pair.$2.setAll(0,pair.$1);}
  checkout.setAll(0,source.checkout);brief.setAll(0,source.brief);
  bills.addAll(source.bills);records.addAll(source.records);log.addAll(source.log);
 }
 Club(this.now):gymName='Ultimate Fitness',tenantId='demo',branches=demoBranches,brandColor=0xff791d33{
 for(var b=1;b<=3;b++){
   for(int j=1;j<=15;j++){
    final n=j<=10?(b-1)*10+j:30+(b-1)*5+j-10;
    staff[n]={'id':n,'name':j<=10?'${coaches[j-1]} ${branches[b]}':'${named[j]} $b','branch':b,'job':j<=10?'Trainer':'Reception','salary':j<=10?3100+j*50:2600,'percent':j<=10?10:0,'inside':false};
   }
   for(int j=0;j<5;j++){addClass(b,['Yoga','Strength','Zumba','CrossFit','Pilates'][j],(b-1)*10+j+1,clubDate(today.add(Duration(days:j+1))),hh(420+j*120),12);}
   for(final entry in {'Suppliers':'Gulf Fitness','Equipment':'Treadmill 01','Coupons':'WELCOME10','Subscriptions':'Pro annual','Trainer shifts':'Maya 08:00-16:00','Progress':'5 km in 28 min','Scheduled reminders':'Renewal 17:00','PT sessions':'Personal training','Trial passes':'Trial 01','Guest passes':'Guest 01'}.entries){
    records.add({'kind':entry.key,'branch':b,'date':dt,'member':(b-1)*500+1,'name':entry.value,'percent':10,'trainer':(b-1)*10+1});
   }
   for(int n=0;n<24;n++){
    final day=clubDate(DateTime.utc(today.year,today.month-n,1));
    for(final item in {'Rent':8500+500*b,'Payroll':staff.values.where((s)=>s['branch']==b).fold<int>(0,(t,s)=>t+numOf(s['salary'])),'Utilities':1100+n*11,'Counter sales':1350+b*200+n*3}.entries){
     records.add({'kind':item.key=='Counter sales'?'Sales':'Expenses','name':item.key,'amount':item.value,'branch':b,'date':day});
    }
   }
 }
 for(int i=1;i<=100;i++){
  products[i]={'id':i,'branch':1+(i-1)%3,'name':'${['Whey','Shaker','Gloves','Towel','Bands','Mat','Creatine','Bar','Bottle','Straps'][(i-1)%10]} $i','price':12+i%13*5,'quantity':i*7%53};
 }
 final months=List.generate(24,(n)=>List.generate(27,(j)=>clubDate(DateTime.utc(today.year,today.month-n,j+1))));
 for(int i=1;i<=1500;i++){
  final b=1+(i-1)~/500;
  final joined=i%5==0?today.subtract(Duration(days:(i*13)%650+1)):start.subtract(Duration(days:i%365+1));
  final exp=clubDate(today.add(Duration(days:i%13==0?-1-i%20:(i*7)%45)));
  final fee=120+30*b+(i%4==0?90:0);
  final m=members[i]={'id':i,'branch':b,'name':i==105?'Muhammad Shafeeq':'${named[(i-1)%25]} ${surnames[((i-1)~/25)%20]}','phone':'000${i.toString().padLeft(6,"0")}','trainer':(b-1)*10+1+(i*7+i~/13)%10,'plan':i%4==0?'Plus':'Basic','joined':clubDate(joined),'expires':exp,'fee':fee,'due':0,'consent':i%3!=0,'birthday':clubDate(today.subtract(Duration(days:365*28+i%365))),'pt':i%6,'frozen':i%71==0,'family':i%20==0?i-1:0,'cross':i%4==0};
  for(int n=0;n<24;n++){
    final date=months[n][i%27];
    if(date.compareTo(dt)>0||date.compareTo(m['joined'])<0||date.compareTo(exp)>0)continue;
    final paid=n==0&&i%8==0?0:fee;
    m['due']+=fee-paid;
    bills.add({'id':bills.length+1,'branch':b,'member':i,'date':date,'amount':fee,'paid':paid,'kind':'Renewal','vat':5});
  }
  final arr=arrival(m,today);
  if(arr!=null)visits[i]={'member':i,'branch':b,'in':hh(arr),'out':i%6==0?'':hh(arr+55+i%35),'method':['QR','RFID','Biometric'][i%3]};
 }
 }
 void addClass(int b,String name,int trainer,String day,String time,int cap){
   final i=classes.length+1;classes[i]={'id':i,'branch':b,'name':name,'trainer':trainer,'date':day,'time':time,'capacity':cap,'booked':<int>[],'wait':<int>[],'cancel':false};
 }
 int? arrival(RowData m,DateTime date){
   if(!demo){
     final visit=pastVisits[clubDate(date)]?[m['id']];
     return visit==null?null:mins(visit['in']);
   }
   final n=today.difference(date).inDays,i=m['id'] as int;
   if(n<0||i>1500||n<21&&(i%17==0||i%13==0)||n==0&&m['frozen']==true)return null;
   if((i*17+n*31+i*n*7+i*i%83)%101>=39&&!(i==105&&n%3==0))return null;
   if(i%5==0&&n>=i*13%650+2)return null;
   return i==105?390:330+(i*71+n*41)%780;
 }
 int idle(RowData m){
  if(visits.containsKey(m['id']))return 0;
  for(int n=1;n<=60;n++){if(arrival(m,today.subtract(Duration(days:n)))!=null)return n;}
  return math.min(61,today.difference(DateTime.parse(m['joined']+'T00:00:00Z')).inDays);
 }
 String label(RowData m)=>'#${m["id"]}  ${m["name"]}';
 bool can(String role,String op){
   if(role=='Owner')return true;
   if(role=='Reception')return !moneyReports.contains(op)&&!['Set VAT','Set salary','Set commission','Add expense','Update subscription','Set permission','Add trainer','Add staff','Draft campaign','Set capacity','Set cancellation window','Automatic checkout','Set absence rule','Set opening briefing'].contains(op);
   if(['Members','Profiles','Pass','Attendance','Inside now','Classes','Bookings','Waitlist','Book class','Cancel booking','Progress','PT balances','PT sessions','Check-ins','Check-outs','Expiry'].contains(op))return true;
   if(role=='Trainer')return ['Log PT session','Record progress','Trainer shifts'].contains(op);
   return role=='Member'&&['Dues','Invoices','Payments'].contains(op);
 }
 bool visible(RowData m,String role,int b)=>(b==0||b==m['branch'])&&(role!='Trainer'||m['trainer']==1)&&(role!='Member'||m['id']==105);
 DateTime since(String period)=>switch(period){'Yesterday'=>today.subtract(const Duration(days:1)),'This week'=>today.subtract(Duration(days:today.weekday-1)),'This month'=>DateTime.utc(today.year,today.month),'Last month'=>DateTime.utc(today.year,today.month-1),'6 months'=>DateTime.utc(today.year,today.month-5),'12 months'=>DateTime.utc(today.year,today.month-11),'24 months'=>start,_=>today};
 DateTime until(String period)=>switch(period){'Yesterday'=>since(period),'Last month'=>DateTime.utc(today.year,today.month,0),_=>today};
 String status(RowData m)=>m['frozen']==true?'Frozen':dt.compareTo(m['expires'])>0?'Expired':visits[m['id']]?['out']==''?'Inside':'Active';
 String trainerName(RowData m)=>staff[m['trainer']]?['name']??'Unassigned';
 int occupied(int b)=>visits.values.where((v)=>v['out']==''&&(b==0||v['branch']==b)).length;
 bool expiring(RowData m)=>m['expires'].toString().compareTo(dt)>=0&&m['expires'].toString().compareTo(clubDate(today.add(const Duration(days:7))))<=0;


 void apply(RowData a,String role){
  final op=a['op'] as String;
  ensure(writes.containsKey(op)&&can(role,op),'This role cannot make that change.');
  String str(String k)=>'${a[k]??""}'.trim();
  int n(String k)=>numOf(a[k]);
  final b=n('branch'),id=n('member');
  final m=members[id]??{},c=classes[n('class')]??{},p=products[n('product')]??{},s=staff[n('staff')]??{},t=staff[n('trainer')]??{};
  ensure(b>=1&&b<branches.length,'Choose one branch.');
  for(final k in writes[op]!.split(' ').where((e)=>e.isNotEmpty)){
   ensure(str(k).isNotEmpty&&str(k).length<=160,'Enter $k.');
   if('member trainer staff relative class quantity capacity product price amount days months weeks percent hours'.split(' ').contains(k)){
    ensure(n(k)>0&&n(k)<=999999||['hours','percent'].contains(k)&&str(k)=='0','Enter a valid number for $k.');
   }
   if(k=='date')ensure(DateTime.tryParse(str(k))!=null&&clubDate(DateTime.parse(str(k)))==str(k),'Use YYYY-MM-DD.');
   if(k=='time')ensure(RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(str(k)),'Use HH:mm.');
   if(k=='phone')ensure(RegExp(r'^\+?\d{6,15}$').hasMatch(str(k)),'Enter 6–15 digits.');
   if(k=='percent')ensure(n(k)<=100,'Use 0–100 percent.');
   if(k=='plan')ensure(['Basic','Plus','Family'].contains(str(k)),'Choose a valid plan.');
   if(k=='member')ensure(m.isNotEmpty&&(visible(m,role,b)||((op=='Check in'&&m['cross']==true||op=='Check out'&&visits[id]?['branch']==b)&&visible(m,role,0))),'Check member ID and branch.');
   if(k=='trainer')ensure(t['job']=='Trainer'&&t['branch']==b,'Choose a local trainer.');
   if(k=='staff')ensure(s['branch']==b,'Check staff ID.');
   if(k=='product')ensure(p['branch']==b,'Check product ID.');
   if(k=='class')ensure(c['branch']==b&&c['cancel']==false&&(role!='Trainer'||c['trainer']==1),'Check class ID and branch.');
  }
  final amount=n('amount'),q=n('quantity'),name=str('name');
  final clock=str('clock').isEmpty?hh(now.hour*60+now.minute):str('clock');
  void record(String kind,[RowData extra=const {}])=>records.add({...a,'branch':b,'member':id,'kind':kind,'date':str('date').isEmpty?dt:str('date'),...extra});
  void invoice(int total,int paid,String kind,{int? person})=>bills.add({'id':bills.length+1,'branch':b,'member':person??id,'date':dt,'amount':total,'paid':paid,'kind':kind,'vat':vat[b]});
  switch(op){
   case 'Add member':
    ensure(!members.values.any((v)=>v['phone']==str('phone')),'Phone already registered.');
    final i=members.length+1,fee=120+30*b+(str('plan')=='Plus'?90:0);
    members[i]={'id':i,'name':name,'branch':b,'phone':str('phone'),'joined':dt,'expires':clubDate(shift(today,1)),'plan':str('plan'),'fee':fee,'due':fee,'trainer':demo?(b-1)*10+1:0,'pt':0,'consent':false};
    invoice(fee,0,'New',person:i);
   case 'Edit name':m['name']=name;
   case 'Edit phone':ensure(!members.values.any((v)=>v['id']!=id&&v['phone']==str('phone')),'Duplicate phone.');m['phone']=str('phone');
   case 'Emergency contact':m['emergency']=str('phone');
   case 'Set birthday':ensure(str('date').compareTo(dt)<0,'Enter a past date.');m['birthday']=str('date');
   case 'Freeze':case 'Unfreeze':ensure(visits[id]?['out']!='','Check out first.');m['frozen']=op=='Freeze';
   case 'Transfer':
    final dest=branches.indexOf(str('destination'));ensure(dest>0&&dest!=b&&visits[id]?['out']!='','Check destination or check out first.');
    ensure(!classes.values.any((v)=>v['booked'].contains(id)||v['wait'].contains(id)),'Cancel existing bookings first.');
    m['branch']=dest;m['trainer']=demo?1+(dest-1)*10:0;
   case 'Change plan':m['plan']=str('plan');m['fee']=120+30*b+(str('plan')=='Plus'?90:0);
   case 'Link family':ensure(members[n('relative')]?['branch']==b&&n('relative')!=id,'Select another member in this branch.');m['family']=n('relative');
   case 'Guest pass':case 'Trial pass':ensure(n('days')<=30,'Use 1–30 days.');record(op=='Guest pass'?'Guest passes':'Trial passes',{'note':'Until ${clubDate(today.add(Duration(days:n("days"))))}'});
   case 'Renew':
    ensure(n('months')<=24,'Use 1–24 months.');
    final old=DateTime.parse(m['expires']+'T00:00:00Z'),total=numOf(m['fee'])*n('months');
    m['expires']=clubDate(shift(old.isBefore(today)?today:old,n('months')));m['due']+=total;invoice(total,0,'Renewal');
   case 'Assign trainer':m['trainer']=n('trainer');
   case 'Enable cross-branch':case 'Disable cross-branch':m['cross']=op.startsWith('Enable');
   case 'Check in':
    ensure(status(m)=='Active'&&visits[id]?['out']!=''&&occupied(b)<capacity[b],'Membership inactive, already inside or branch full.');
    ensure(['Desk','QR','RFID','Biometric'].contains(str('method')),'Choose an attendance method.');
    visits[id]={'branch':b,'member':id,'in':clock,'out':'','method':str('method')};
   case 'Check out':ensure(visits[id]?['out']==''&&visits[id]?['branch']==b,'No open visit here.');visits[id]!['out']=clock;
   case 'Close open visits':for(final v in visits.values){if(v['branch']==b&&v['out']=='')v['out']=clock;}
   case 'Record payment':case 'Apply coupon':
    int value=amount;
    if(op=='Apply coupon'){
     final coupon=records.where((v)=>v['kind']=='Coupons'&&v['branch']==b&&v['name']==str('coupon')).firstOrNull;
     ensure(coupon!=null&&!log.any((e)=>e['op']==op&&numOf(e['member'])==id&&e['coupon']==a['coupon']),'Invalid or already used coupon.');
     value=(numOf(m['due'])*numOf(coupon!['percent']))~/100;
    }
    ensure(value>0&&value<=numOf(m['due']),'Check outstanding balance.');
    m['due']-=value;var left=value;
    for(int index=0;index<bills.length;index++){
     if(bills[index]['member']!=id||bills[index]['amount']==0)continue;
     final bill=bills[index]=Map<String,dynamic>.of(bills[index]);
     final field=op=='Apply coupon'?'discount':'settled';
     final used=math.min(left,numOf(bill['amount'])-numOf(bill['paid'])-numOf(bill['discount'])-numOf(bill['settled']));
     bill[field]=numOf(bill[field])+used;left-=used;if(left==0)break;
    }
    if(op=='Record payment')invoice(0,value,'Receipt');
   case 'Add expense':record('Expenses',{'amount':amount});
   case 'Set VAT':vat[b]=n('percent');
   case 'Add staff':case 'Add trainer':
    final i=staff.length+1;staff[i]={'id':i,'name':name,'branch':b,'job':op=='Add trainer'?'Trainer':'Reception','salary':0,'percent':0,'inside':false};
   case 'Set salary':s['salary']=amount;
   case 'Set commission':t['percent']=n('percent');
   case 'Clock in':case 'Clock out':s['inside']=op=='Clock in';
   case 'Trainer shift':record('Trainer shifts',{'name':t['name']});
   case 'PT package':m['pt']+=q;m['due']+=amount;invoice(amount,0,'PT package');
   case 'Log PT session':ensure(m['pt']>0,'No PT sessions remaining.');m['pt']--;record('PT sessions',{'trainer':m['trainer'],'name':label(m)});
   case 'Record progress':record('Progress',{'name':label(m)});
   case 'Schedule class':case 'Recurring class':
    final count=op=='Recurring class'?n('weeks'):1;
    ensure(count<=52&&n('capacity')<=capacity[b],'Check weekly count and capacity.');
    final dates=List.generate(count,(i)=>clubDate(DateTime.parse(str('date')+'T00:00:00Z').add(Duration(days:7*i))));
    ensure(dates.first.compareTo(dt)>=0&&!classes.values.any((v)=>v['trainer']==n('trainer')&&v['cancel']==false&&dates.contains(v['date'])&&v['time']==str('time')),'Past date or trainer conflict.');
    for(final date in dates){addClass(b,name,n('trainer'),date,str('time'),n('capacity'));}
   case 'Book class':case 'Cancel booking':
    final booked=c['booked'] as List<int>,wait=c['wait'] as List<int>;
    final hours=DateTime.parse('${c["date"]}T${c["time"]}:00Z').difference(DateTime.parse('${dt}T$clock:00Z')).inMinutes;
    if(op=='Book class'){
     ensure(hours>0&&!booked.contains(id)&&!wait.contains(id)&&m['frozen']!=true&&c['date'].toString().compareTo(m['expires'])<=0,'Already booked, past session or invalid membership.');
     (booked.length<c['capacity']?booked:wait).add(id);
    }else{
     ensure(hours>=60*window[b],'Cancellation window closed.');
     if(booked.remove(id)){if(wait.isNotEmpty)booked.add(wait.removeAt(0));}else{ensure(wait.remove(id),'No booking found.');}
    }
   case 'Cancel class':c['cancel']=true;c['booked'].clear();c['wait'].clear();
   case 'Add product':final i=products.length+1;products[i]={'id':i,'branch':b,'name':name,'quantity':q,'price':n('price')};
   case 'Restock':p['quantity']+=q;
   case 'Change price':p['price']=n('price');
   case 'Sell':ensure(p['quantity']>=q,'Insufficient stock.');p['quantity']-=q;record('Sales',{'amount':numOf(p['price'])*q,'name':'$q × ${p["name"]}','vat':vat[b]});
   case 'Add supplier':record('Suppliers');
   case 'Maintenance':case 'Add equipment':record('Equipment');
   case 'Create coupon':ensure(!records.any((v)=>v['kind']=='Coupons'&&v['branch']==b&&v['name']==name),'Duplicate coupon.');record('Coupons');
   case 'Opt in':case 'Opt out':m['consent']=op=='Opt in';
   case 'Draft reminder':case 'Schedule reminder':case 'Payment request':
    ensure(m['consent']==true,'Member has not opted in.');record(op=='Schedule reminder'?'Scheduled reminders':'Message drafts',{'name':label(m),'note':op=='Payment request'?'Payment request AED $amount · not sent':str('note')});
   case 'Draft campaign':
    final audience=str('audience');ensure(['All','Birthday','Absent','Renewal','Dues'].contains(audience),'Choose an audience.');
    final group=members.values.where((v)=>v['branch']==b&&v['consent']==true&&(switch(audience){'Birthday'=>v['birthday']?.toString().substring(5)==dt.substring(5),'Absent'=>idle(v)>=absence[b],'Renewal'=>expiring(v),'Dues'=>v['due']>0,_=>true})).map((v)=>v['id']).toList();
    ensure(group.isNotEmpty,'No opted-in recipients.');record('Message drafts',{'name':'$audience · ${group.length} opted in · unsent','recipients':group});
   case 'Update subscription':record('Subscriptions');
   case 'Set permission':record('Branch permissions',{'name':s['name'],'note':str('permission')});
   case 'Add document':case 'Add photo':ensure(str('data').isNotEmpty,'Choose a file.');if(op=='Add photo')m['photo']=str('data');record('Documents',{'name':str('file')});
   case 'Automatic checkout':checkout[b]=str('time');
   case 'Set capacity':ensure(n('capacity')>=occupied(b),'Below live occupancy.');capacity[b]=n('capacity');
   case 'Set absence rule':ensure(n('days')<=60,'Use 1–60 days.');absence[b]=n('days');
   case 'Set cancellation window':window[b]=n('hours');
   case 'Set opening briefing':brief[b]=str('time');
   default:throw const FormatException('Unsupported operation.');
  }
  log.add({...a,'role':role,'branch':b,'clock':clock});
 }


 ClubReport report(String op,int b,String period,{int member=0,String role='Owner',String search='',int invoice=0,String? from,String? to}){
  ensure(catalog.containsKey(op)&&can(role,op)&&periods.contains(period)&&b>=0&&b<branches.length,'Choose an available report.');
  final lo=from??clubDate(since(period)),hi=to??clubDate(until(period));
  ensure(lo.compareTo(clubDate(start))>=0&&lo.compareTo(hi)<=0&&hi.compareTo(dt)<=0,'Choose dates inside the last 24 months.');
  bool range(String d)=>d.compareTo(lo)>=0&&d.compareTo(hi)<=0;
  bool branch(RowData v)=>b==0||v['branch']==b;
  final list=members.values.where((v)=>visible(v,role,b)&&(member==0||member==v['id'])&&(search.isEmpty||'${label(v)} ${v["phone"]} ${trainerName(v)}'.toLowerCase().contains(search.toLowerCase()))).toList();
  final ids=list.map((v)=>v['id']).toSet();
  final lines=<String>[],bars=<int>[];
  String summary='';
  void line(String value,[int? n]){lines.add(value);if(n!=null)bars.add(n);}
  final finance=['Payments','Collections','Profit','Expenses','Invoices','Invoice PDF','VAT summary','Comparison','Monthly trend','Forecast','Business insights','Briefing','Review alerts','Renewals','Sales'];
  if(finance.contains(op)){
   final income=[0,0,0,0],out=[0,0,0,0],monthly=<String,int>{};
   int tax=0;
   void post(RowData v,int value,bool cost){
    final j=v['branch'] as int;
    (cost?out:income)[j]+=value;
    final month=v['date'].toString().substring(0,7);
    if(!cost){monthly[month]=(monthly[month]??0)+value;final rate=numOf(v['vat']??5);tax+=(100*value*rate/(100+rate)).round();}
   }
   for(final v in bills){
    if(!branch(v)||!range(v['date'])||(role=='Member'||member>0||search.isNotEmpty)&&!ids.contains(v['member']))continue;
    final paid=numOf(v['paid']);post(v,paid,false);
    if(op=='Invoices'||op=='Invoice PDF'&&invoice==v['id']||op=='Payments'&&paid>0||op=='Renewals'&&v['kind']=='Renewal'||op=='Review alerts'&&paid>1500){
     line('INV-${v["id"]} · ${v["date"]} · #${v["member"]} · ${v["kind"]}  |  AED ${v["amount"]} · Paid ${paid+numOf(v["settled"])} · Discount ${v["discount"]??0} · VAT ${v["vat"]}%');
    }
   }
   for(final v in records.where((v)=>branch(v)&&range(v['date'])&&['Sales','Expenses'].contains(v['kind'])&&member==0)){
    post(v,numOf(v['amount']),v['kind']=='Expenses');
    if(op==v['kind']||op=='Review alerts'&&v['kind']=='Expenses'&&numOf(v['amount'])>15000)line('${v["date"]} · ${v["name"]}  |  AED ${v["amount"]}');
   }
   final total=income.reduce((a,b)=>a+b),expenses=out.reduce((a,b)=>a+b);
   if(['Profit','Comparison','Collections','Business insights','Briefing'].contains(op)){
    for(int i=1;i<branches.length;i++){if(b==0||b==i)line('${branches[i]} · In ${income[i]} · Out ${out[i]}  |  Net ${income[i]-out[i]}',op=='Collections'?income[i]:income[i]-out[i]);}
    summary=op=='Briefing'?'${occupied(b)} inside · ${list.where(expiring).length} due to renew · AED $total collected':op=='Collections'?'AED $total collected':'AED ${total-expenses} net · AED $total income';
    if(op=='Business insights')line('${list.where((v)=>v["due"]>0).length} unpaid accounts · ${list.where((v)=>idle(v)>=14).length} inactive for 14 days');
   }else if(op=='VAT summary'){summary='AED ${(tax/100).toStringAsFixed(2)} included VAT';line('Gross receipts AED $total · sample tax settings');}
   else if(op=='Monthly trend'||op=='Forecast'){
    final keys=monthly.keys.toList()..sort();
    for(final k in keys){line('$k  |  AED ${monthly[k]}',monthly[k]);}
    final last=keys.where((k)=>k!=dt.substring(0,7)).toList().reversed.take(3);
    summary=op=='Forecast'?(last.isEmpty?'Select 6+ months':'AED ${last.fold<int>(0,(v,k)=>v+monthly[k]!)~/last.length} next month · recent average'):'AED $total collected';
   }else if(op=='Expenses'){summary='AED $expenses expenses';}
   else if(op=='Review alerts'){summary='${lines.length} large transactions to review';}
   else if(op=='Invoice PDF'){ensure(lines.isNotEmpty,'No invoice in this branch and period.');}
   if(['Invoices','Payments','Renewals','Sales','Expenses'].contains(op))lines.sort((a,b)=>b.compareTo(a));
  }else if(['Check-ins','Check-outs','Attendance','Peak hours','Visit methods','Attendance forecast','Inside now'].contains(op)){
   final group=<String,int>{};int count=0;
   final begin=op=='Inside now'?today:DateTime.parse(lo+'T00:00:00Z');
   for(var d=op=='Inside now'?today:DateTime.parse(hi+'T00:00:00Z');!d.isBefore(begin);d=d.subtract(const Duration(days:1))){
    final key=clubDate(d);
    for(final m in d==today&&b!=0?members.values.where((v)=>visible(v,role,0)&&visits[v['id']]?['branch']==b&&(member==0||member==v['id'])&&(search.isEmpty||label(v).toLowerCase().contains(search.toLowerCase()))):list){
     final id=m['id'] as int;
     final v=d==today?visits[id]:pastVisits[key]?[id];
     if(!demo && (v==null || !branch(v)))continue;
     final at=d==today?(v==null?null:mins(v['in'])):arrival(m,d);
     if(at==null)continue;
     final end=d==today||!demo?v!['out'] as String:hh(at+55+id%35);
     if(op=='Check-outs'&&end.isEmpty||op=='Inside now'&&end.isNotEmpty)continue;
     final method=d==today||!demo?v!['method'].toString():['QR','RFID','Biometric'][id%3];
     count++;
     final bucket=op=='Visit methods'?method:op=='Peak hours'?hh(at~/60*60):op=='Attendance forecast'?'Weekday ${d.weekday}':key;
     group[bucket]=(group[bucket]??0)+1;
     if(lines.length<500&&!['Peak hours','Visit methods','Attendance forecast'].contains(op))line('${label(m)}  |  $key · ${hh(at)} – ${end.isEmpty?"Inside":end} · $method');
    }
   }
   summary='$count visits';
   if(lines.isEmpty||count>500){
    lines.clear();final keys=group.keys.toList()..sort((a,b)=>group[b]!.compareTo(group[a]!));
    for(final k in keys){line('$k  |  ${group[k]} visits',group[k]);}
    if(keys.isNotEmpty&&op=='Attendance forecast')summary='Busiest historical day · ${keys.first}';
   }
  }else if(['Trainers','Trainer performance','Staff','Commission','Payroll'].contains(op)){
   for(final s in staff.values.where(branch)){
    if(!['Staff','Payroll'].contains(op)&&s['job']!='Trainer')continue;
    final clients=list.where((m)=>m['trainer']==s['id']).length;
    final sessions=records.where((v)=>v['kind']=='PT sessions'&&v['trainer']==s['id']).length;
    line('#${s["id"]} ${s["name"]}  |  ${switch(op){'Payroll'=>'AED ${s["salary"]} / month','Commission'=>'${s["percent"]}% · AED ${sessions*numOf(s["percent"])} on AED 100/session','Staff'=>'${s["job"]} · ${s["inside"]?"In":"Out"}',_=>'$clients members · $sessions PT visits'}}');
   }
  }else if(['Classes','Bookings','Waitlist'].contains(op)){
   for(final c in classes.values.where((v)=>branch(v)&&v['cancel']==false&&(role!='Trainer'||v['trainer']==1))){
    final label='#${c["id"]} ${c["name"]} · ${c["date"]} ${c["time"]}';
    if(op=='Classes'){line('$label  |  ${c["booked"].length}/${c["capacity"]} · ${staff[c["trainer"]]!["name"]}');}
    else{for(final id in c[op=='Bookings'?'booked':'wait']){if(ids.contains(id))line('$label  |  Member #$id');}}
   }
  }else if(op=='Products'||op=='Low stock'){
   for(final p in products.values.where(branch)){if(op=='Products'||p['quantity']<10)line('#${p["id"]} ${p["name"]}  |  ${p["quantity"]} left · AED ${p["price"]}');}
  }else if(op=='Audit log'){
    for(final v in log.reversed.where(branch)){line('${v["clock"]} · ${v["role"]}  |  ${v["op"]} · ${branches[v["branch"]]} ${v["member"]??""}');}
  }else if(op=='Marketing ideas'){
   line('Invite ${list.where((v)=>v["consent"]==true&&idle(v)>=14).length} opted-in inactive members to a free return session.');
   line('Offer a renewal consultation to ${list.where((v)=>v["consent"]==true&&expiring(v)).length} opted-in members this week.');
  }else if(['Progress','PT sessions','Scheduled reminders','Documents','Message drafts','Equipment','Branch permissions','Subscriptions','Suppliers','Coupons','Trainer shifts','Trial passes','Guest passes'].contains(op)){
   for(final r in records.reversed.where((v)=>branch(v)&&v['kind']==op)){
    if((member!=0||role=='Trainer'||role=='Member')&&numOf(r['member'])!=0&&!ids.contains(r['member']))continue;
    line([r['date'],r['time'],r['name'],r['phone'],r['note'],if(r['amount']!=null)'AED ${r["amount"]}',if(op=='Coupons')'${r["percent"]}%'].whereType<String>().join(' · '));
   }
  }else{
   int dues=0;
   for(final m in list){
    final statusText=status(m),due=numOf(m['due']);
    if(!(switch(op){'Inactive'=>idle(m)>=absence[m['branch']],'Churn risk'=>idle(m)>=14||due>0&&expiring(m),'Expired'=>statusText=='Expired','Frozen'=>statusText=='Frozen','Signups'=>range(m['joined']),'Expiry'||'Renewal leads'=>expiring(m),'Dues'=>due>0,'Family memberships'=>numOf(m['family'])>0,'Birthday list'=>m['birthday']?.toString().substring(5)==dt.substring(5),_=>true}))continue;
    dues+=due;
    line('${label(m)}  |  ${switch(op){'Inactive'||'Churn risk'=>'${idle(m)} days away · AED $due due','Consents'=>m['consent']==true?'Opted in':'Opted out','Family memberships'=>'Linked to #${m["family"]}','PT balances'=>'${m["pt"]} sessions left','Signups'=>m['joined'],_=>'${m["plan"]} · $statusText · ${m["expires"]} · ${trainerName(m)} · AED $due due'}}');
   }
   if(op=='Dues')summary='AED $dues due · ${lines.length} members';
  }
  return ClubReport(op,summary.isEmpty?'${lines.length} records':summary,lines,bars);
 }
}
