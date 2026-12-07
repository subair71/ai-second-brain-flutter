import 'gym.dart';

enum Sector {
 trading('Trading','Harbour Supply','Sales, stock & receivables','12 products', [Measure.sales,Measure.orders,Measure.stock,Measure.low,Measure.units]),
 cleaning('Cleaning','Dune Cleaning','Bookings, crews & completed jobs','12 cleaners',[Measure.bookings,Measure.completed,Measure.pending,Measure.cancelled,Measure.staff,Measure.absent,Measure.sales]),
 construction('Construction','Crescent Build','Site progress, workforce & costs','6 projects',[Measure.progress,Measure.workers,Measure.materials,Measure.labour,Measure.sales]),
 gym('Gym','Pulse Fitness','Members, attendance & fees','500 members',[]);
 final String title,company,subtitle,headline;
 final List<Measure> special;
 const Sector(this.title,this.company,this.subtitle,this.headline,this.special);
 List<Measure> get reports=>[...special,Measure.dues,Measure.paid,Measure.cost,Measure.profit];
}
enum Measure {
 sales('Revenue','വരുമാനം','sales|revenue|income|billing|വിൽപ്പന|വില്പന|വരുമാന|സെയിൽ'),
 orders('Orders','ഓർഡറുകൾ','order|ഓർഡ'),
 stock('Stock on hand','സ്റ്റോക്ക്','stock|inventory|സ്റ്റോക്ക്'),
 low('Low stock','കുറഞ്ഞ സ്റ്റോക്ക്','low stock|reorder|സ്റ്റോക്ക് കുറ'),
 units('Units sold','വിറ്റ എണ്ണം','units sold|quantity|എത്ര എണ്ണം'),
 bookings('Bookings','ബുക്കിങ്ങുകൾ','booking|jobs|ബുക്കിങ്|ബുക്കിംഗ്'),
 completed('Completed jobs','പൂർത്തിയായ ജോലികൾ','complete|finished|പൂർത്തി'),
 pending('Pending jobs','ബാക്കിയുള്ള ജോലികൾ','pending job|scheduled|pending booking'),
 cancelled('Cancellations','റദ്ദാക്കിയവ','cancel|റദ്ദാ'),
 staff('Staff on duty','ജോലിക്കെത്തിയവർ','staff|attendance|cleaners|ജീവനക്കാ'),
 absent('Absent staff','ഹാജരാകാത്തവർ','absent|വരാത്ത'),
 progress('Site progress','നിർമാണ പുരോഗതി','progress|status|പുരോഗതി'),
 workers('Workers on site','തൊഴിലാളികൾ','worker|manpower|തൊഴിലാളി'),
 materials('Material cost','സാധനങ്ങളുടെ ചെലവ്','material|മെറ്റീരിയൽ'),
 labour('Labour cost','തൊഴിലാളികളുടെ ചെലവ്','labour|labor|കൂലി'),
 dues('Outstanding','കുടിശ്ശിക','unpaid|outstanding|receivable|balance|due|കുടിശ്ശിക'),
 paid('Collected','ലഭിച്ച തുക','paid|payment|collection|collected|ലഭിച്ച'),
 cost('Expenses','ചെലവ്','cost|expense|ചെലവ്|ചിലവ്'),
 profit('Gross profit','മൊത്ത ലാഭം','profit|margin|ലാഭ');
 final String title,ml,words;
 const Measure(this.title,this.ml,this.words);
 bool get snapshot=>[stock,low,progress].contains(this);
 bool get money=>[sales,dues,paid,cost,profit,materials,labour].contains(this);
 String get period=>snapshot||[staff,absent,workers,bookings,pending].contains(this)?'today':this==dues?'year':'month';
}
class WorkQuery extends GymRequest {
 final Sector sector;
 final Measure measure;
 final String filter;
 WorkQuery(this.sector,this.measure,String words,{this.filter='',String period='default',String group='none',String order='default',int limit=0,String start='',String end='',bool ml=false,bool pdf=false,bool chart=false}):
 super(GymTopic.payments,words,period:period=='default'?measure.period:period,group:group,order:order,limit:limit,start:start,end:end,malayalam:ml,pdf:pdf,chart:chart);
 @override Map<String,dynamic> get context=>{'sector':sector.name,'measure':measure.name,'filter':filter,'period':period,'start':start,'end':end,'group':group,'order':order,'limit':limit};
 @override WorkQuery copy(String text,{bool pdf=false,bool? ml,bool? chart})=>WorkQuery(sector,measure,text,filter:filter,period:period,start:start,end:end,group:group,order:order,limit:limit,pdf:pdf,ml:ml??malayalam,chart:chart??this.chart);
}
extension ReportLabels on GymReport {
 String get heading=>switch(request){WorkQuery q=>q.measure.title,_=>request.topic.title};
 String get business=>switch(request){WorkQuery q=>q.sector.title,_=>'Gym'};
}
WorkQuery? localWork(Sector s,String text,WorkQuery? previous){
 final v=text.toLowerCase();
 bool has(String p)=>RegExp(p).hasMatch(v);
 final pdf=has('pdf|പി ഡി എഫ്'),ml=has(r'[\u0D00-\u0D7F]'),chart=has('graph|chart|ഗ്രാഫ്');
 final m=[Measure.profit,Measure.dues,Measure.low,Measure.absent,Measure.cancelled,Measure.pending,Measure.completed,Measure.materials,Measure.labour,...s.reports].where((m)=>s.reports.contains(m)&&has(m.words)).firstOrNull;
 if(m==null)return (pdf||chart)&&previous?.sector==s?previous?.copy(text,pdf:pdf,chart:chart,ml:ml):null;
 final period=localGym('expenses $v',null)?.period??'default';
 return WorkQuery(s,m,text,period:period,ml:ml,pdf:pdf,chart:chart,group:has('monthly|month by month|മാസം തിരിച്ച്')?'month':'none');
}
