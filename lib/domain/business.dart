import 'gym.dart';

enum Sector {
 trading('Trading','Harbour Supply','Sales, stock & receivables','12 products', [Measure.sales,Measure.orders,Measure.stock,Measure.low,Measure.units]),
 cleaning('Cleaning','Dune Cleaning','Bookings, crews & completed jobs','12 cleaners',[Measure.bookings,Measure.completed,Measure.pending,Measure.cancelled,Measure.staff,Measure.absent,Measure.sales]),
 construction('Construction','Crescent Build','Site progress, workforce & costs','6 projects',[Measure.progress,Measure.workers,Measure.materials,Measure.labour,Measure.sales]),
 consultancy('Business Consultancy','Gulf Advisory','Leads, cases, licences & visas','12 client accounts',[Measure.cases,Measure.completed,Measure.pending,Measure.hours,Measure.sales]),
 grocery('Grocery','Olive Market','POS, inventory, expiry & deliveries','12 grocery items',[Measure.sales,Measure.orders,Measure.stock,Measure.low,Measure.units,Measure.expiry]),
 hotel('Hotel','Cove Hotel','Rooms, guests, dining & housekeeping','24 rooms',[Measure.occupied,Measure.vacant,Measure.arrivals,Measure.departures,Measure.occupancy,Measure.sales]),
 gym('Gym','Pulse Fitness','Members, attendance & fees across 3 branches','1,500 members',[]);
 final String title,company,subtitle,headline;
 final List<Measure> special;
 const Sector(this.title,this.company,this.subtitle,this.headline,this.special);
 List<Measure> get reports=>[...special,Measure.dues,Measure.paid,Measure.cost,Measure.profit,...registers];
 List<Measure> get registers=>switch(this){
Sector.trading=>[Measure.quotes,Measure.purchases,Measure.delivery,Measure.returns,Measure.suppliers,Measure.credit],
Sector.cleaning=>[Measure.recurring,Measure.inspections,Measure.complaints,Measure.supplies,Measure.roster,Measure.transport],
Sector.construction=>[Measure.boq,Measure.logs,Measure.milestones,Measure.materialsReq,Measure.subcontracts,Measure.equipment,Measure.safety,Measure.snags,Measure.variation,Measure.claims,Measure.permits,Measure.drawings,Measure.timesheets,Measure.handover,Measure.budget],
Sector.consultancy=>[Measure.prospects,Measure.meetings,Measure.proposals,Measure.documents,Measure.licences,Measure.visa,Measure.renewals,Measure.retainers,Measure.tasks],
Sector.grocery=>[Measure.po,Measure.waste,Measure.offers,Measure.loyalty,Measure.homeorders,Measure.refund,Measure.batches],
Sector.hotel=>[Measure.reservations,Measure.housekeeping,Measure.service,Measure.tables,Measure.kitchen,Measure.maintenance,Measure.laundry,Measure.feedback,Measure.events],
Sector.gym=>[]};
 String get deskTitle=>switch(this){Sector.gym=>'Member desk',Sector.construction=>'Site manager',Sector.trading=>'Sales & inventory',Sector.cleaning=>'Job manager',Sector.consultancy=>'Client cases',Sector.grocery=>'Checkout & stock',Sector.hotel=>'Front desk'};
}
enum Measure {
 cases('Client cases','കേസുകൾ','case|കേസുകൾ'),
 hours('Billable hours','മണിക്കൂറുകൾ','hours|മണിക്കൂർ'),
 expiry('Expiry in 7 days','കാലാവധി','expiry|expire|കാലാവധി'),
 occupied('Occupied rooms','ഉപയോഗത്തിലുള്ള മുറികൾ','occupied'),
 vacant('Available rooms','ഒഴിവുള്ള മുറികൾ','vacant|available room|ഒഴിവുള്ള'),
 arrivals('Guest check-ins','ചെക്ക് ഇൻ','check in|check-in|arrival'),
 departures('Guest check-outs','ചെക്ക് ഔട്ട്','check out|check-out|departure'),
 occupancy('Occupancy rate','ഒക്യുപ്പൻസി','occupancy'),
 quotes('Quotations','ക്വട്ടേഷനുകൾ','quotations|ക്വട്ടേഷനുകൾ','Draft|Sent|Accepted'),
 purchases('Purchase orders','പർച്ചേസ്','purchase orders|പർച്ചേസ്','Ordered|Shipped|Received'),
 delivery('Deliveries','ഡെലിവറി','deliveries|ഡെലിവറി','Packed|Dispatched|Delivered'),
 returns('Returns','മടക്കങ്ങൾ','returns|മടക്കങ്ങൾ','Requested|Inspected|Credited'),
 suppliers('Suppliers','വിതരണക്കാർ','suppliers|വിതരണക്കാർ','Prospect|Verified|Active'),
 credit('Credit notes','ക്രെഡിറ്റ് നോട്ട്','credit notes|ക്രെഡിറ്റ് നോട്ട്','Draft|Approved|Issued'),
 recurring('Recurring contracts','കരാറുകൾ','recurring contracts|കരാറുകൾ','Lead|Agreed|Active'),
 inspections('Quality checks','പരിശോധന','quality checks|പരിശോധന','Due|Inspected|Passed'),
 complaints('Complaints','പരാതികൾ','complaints|പരാതികൾ','Open|Assigned|Resolved'),
 supplies('Cleaning supplies','സാധനങ്ങൾ','cleaning supplies|സാധനങ്ങൾ','Requested|Ordered|Issued'),
 roster('Shift roster','ഷിഫ്റ്റ്','shift roster|ഷിഫ്റ്റ്','Planned|Confirmed|Finished'),
 transport('Crew transport','യാത്രകൾ','crew transport|യാത്രകൾ','Planned|Picked up|Arrived'),
 boq('BOQ estimates','എസ്റ്റിമേറ്റ്','boq estimates|എസ്റ്റിമേറ്റ്','Draft|Reviewed|Approved'),
 logs('Daily site logs','സൈറ്റ് ഡയറി','daily site logs|സൈറ്റ് ഡയറി','Draft|Submitted|Verified'),
 milestones('Milestones','ലക്ഷ്യങ്ങൾ','milestones|ലക്ഷ്യങ്ങൾ','Planned|In progress|Complete'),
 materialsReq('Material requests','സാധനങ്ങളുടെ അപേക്ഷ','material requests|സാധനങ്ങളുടെ അപേക്ഷ','Requested|Ordered|Received'),
 subcontracts('Subcontracts','ഉപകരാറുകൾ','subcontracts|ഉപകരാറുകൾ','Tender|Awarded|Closed'),
 equipment('Equipment hire','ഉപകരണങ്ങൾ','equipment hire|ഉപകരണങ്ങൾ','Booked|On site|Returned'),
 safety('Safety inspections','സുരക്ഷാ പരിശോധന','safety inspections|സുരക്ഷാ പരിശോധന','Open|Inspected|Cleared'),
 snags('Snag list','തകരാറുകൾ','snag list|തകരാറുകൾ','Open|Fixed|Verified'),
 variation('Variation orders','മാറ്റങ്ങൾ','variation orders|മാറ്റങ്ങൾ','Proposed|Reviewed|Approved'),
 claims('Progress claims','ക്ലെയിമുകൾ','progress claims|ക്ലെയിമുകൾ','Draft|Submitted|Certified'),
 permits('Permits','അനുമതികൾ','permits|അനുമതികൾ','Pending|Submitted|Approved'),
 drawings('Drawings','ഡ്രോയിങ്ങുകൾ','drawings|ഡ്രോയിങ്ങുകൾ','Draft|Reviewed|Issued'),
 timesheets('Labour timesheets','ജോലി സമയം','labour timesheets|ജോലി സമയം','Logged|Checked|Approved'),
 handover('Handovers','കൈമാറ്റങ്ങൾ','handovers|കൈമാറ്റങ്ങൾ','Planned|Inspected|Signed'),
 budget('Project budgets','ബജറ്റുകൾ','project budgets|ബജറ്റുകൾ','Draft|Reviewed|Approved'),
 prospects('Lead pipeline','ലീഡുകൾ','lead pipeline|ലീഡുകൾ','New|Qualified|Converted'),
 meetings('Appointments','കൂടിക്കാഴ്ചകൾ','appointments|കൂടിക്കാഴ്ചകൾ','Requested|Confirmed|Attended'),
 proposals('Proposals','നിർദേശങ്ങൾ','proposals|നിർദേശങ്ങൾ','Draft|Sent|Accepted'),
 documents('Client documents','രേഖകൾ','client documents|രേഖകൾ','Missing|Received|Verified'),
 licences('Trade licences','ലൈസൻസുകൾ','trade licences|ലൈസൻസുകൾ','Application|Submitted|Issued'),
 visa('Visa cases','വിസ','visa cases|വിസ','Collected|Submitted|Complete'),
 renewals('Renewal reminders','പുതുക്കൽ','renewal reminders|പുതുക്കൽ','Due|Contacted|Renewed'),
 retainers('Retainers','റിട്ടൈനർ','retainers|റിട്ടൈനർ','Proposed|Active|Closed'),
 tasks('Follow-ups','തുടർനടപടികൾ','follow-ups|തുടർനടപടികൾ','Open|Contacted|Closed'),
 po('Supplier orders','വാങ്ങലുകൾ','supplier orders|വാങ്ങലുകൾ','Draft|Ordered|Received'),
 waste('Wastage log','പാഴായത്','wastage log|പാഴായത്','Logged|Checked|Written off'),
 offers('Promotions','ഓഫറുകൾ','promotions|ഓഫറുകൾ','Draft|Active|Ended'),
 loyalty('Loyalty rewards','റിവാർഡുകൾ','loyalty rewards|റിവാർഡുകൾ','Earned|Available|Redeemed'),
 homeorders('Home deliveries','വീട്ടിലേക്കുള്ള ഡെലിവറി','home deliveries|വീട്ടിലേക്കുള്ള ഡെലിവറി','Ordered|Packed|Delivered'),
 refund('Refund requests','റീഫണ്ടുകൾ','refund requests|റീഫണ്ടുകൾ','Requested|Checked|Approved'),
 batches('Batch register','ബാച്ചുകൾ','batch register|ബാച്ചുകൾ','Received|On shelf|Sold out'),
 reservations('Advance reservations','റിസർവേഷൻ','advance reservations|റിസർവേഷൻ','Inquiry|Confirmed|Arrived'),
 housekeeping('Housekeeping','മുറി വൃത്തിയാക്കൽ','housekeeping|മുറി വൃത്തിയാക്കൽ','Dirty|Cleaning|Ready'),
 service('Room service','റൂം സർവീസ്','room service|റൂം സർവീസ്','Requested|Preparing|Delivered'),
 tables('Table bookings','ടേബിൾ ബുക്കിങ്','table bookings|ടേബിൾ ബുക്കിങ്','Reserved|Seated|Closed'),
 kitchen('Kitchen orders','ഭക്ഷണ ഓർഡർ','kitchen orders|ഭക്ഷണ ഓർഡർ','Ordered|Cooking|Served'),
 maintenance('Maintenance','അറ്റകുറ്റപ്പണി','maintenance|അറ്റകുറ്റപ്പണി','Open|Assigned|Fixed'),
 laundry('Laundry','അലക്ക്','laundry|അലക്ക്','Collected|Washing|Returned'),
 feedback('Guest feedback','അഭിപ്രായങ്ങൾ','guest feedback|അഭിപ്രായങ്ങൾ','New|Reviewed|Closed'),
 events('Banquets','വിരുന്നുകൾ','banquets|വിരുന്നുകൾ','Inquiry|Booked|Complete'),
 sales('Revenue','വരുമാനം','sales|revenue|income|billing|വിൽപ്പന|വില്പന|വരുമാന|സെയിൽ'),
 orders('Orders','ഓർഡറുകൾ','order|ഓർഡ'),
 stock('Stock on hand','സ്റ്റോക്ക്','stock|inventory|സ്റ്റോക്ക്'),
 low('Low stock','കുറഞ്ഞ സ്റ്റോക്ക്','low stock|reorder|സ്റ്റോക്ക് കുറ'),
 units('Units sold','വിറ്റ എണ്ണം','units sold|quantity|എത്ര എണ്ണം'),
 bookings('Bookings','ബുക്കിങ്ങുകൾ','booking|jobs|ബുക്കിങ്|ബുക്കിംഗ്'),
 completed('Completed','പൂർത്തിയായ ജോലികൾ','complete|finished|പൂർത്തി'),
 pending('Pending','ബാക്കിയുള്ള ജോലികൾ','pending|scheduled'),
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
 final String flow;
 const Measure(this.title,this.ml,this.words,[this.flow='']);
 List<String> get stages=>flow.split('|');
 bool get snapshot=>[stock,low,progress,expiry].contains(this);
 bool get money=>[sales,dues,paid,cost,profit,materials,labour].contains(this);
 String get period=>snapshot||[occupied,vacant,arrivals,departures,occupancy,staff,absent,workers,bookings,pending,cases].contains(this)?'today':this==dues?'year':'month';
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
 String get business=>switch(request){WorkQuery q=>q.sector.title,_=>branch==null?'Gym':'Gym · ${branch!.title}'};
}
WorkQuery? localWork(Sector s,String text,WorkQuery? previous){
 final v=text.toLowerCase();
 bool has(String p)=>RegExp(p).hasMatch(v);
 final pdf=has('pdf|പി ഡി എഫ്'),ml=has(r'[\u0D00-\u0D7F]'),chart=has('graph|chart|ഗ്രാഫ്');
 final m=[...s.registers,Measure.expiry,Measure.profit,Measure.dues,Measure.low,Measure.absent,Measure.cancelled,Measure.pending,Measure.completed,Measure.materials,Measure.labour,...s.reports].where((m)=>s.reports.contains(m)&&has(m.words)).firstOrNull;
 if(m==null)return (pdf||chart)&&previous?.sector==s?previous?.copy(text,pdf:pdf,chart:chart,ml:ml):null;
 final period=localGym('expenses $v',null)?.period??'default';
 return WorkQuery(s,m,text,period:period,ml:ml,pdf:pdf,chart:chart,group:has('monthly|month by month|മാസം തിരിച്ച്')?'month':'none');
}
