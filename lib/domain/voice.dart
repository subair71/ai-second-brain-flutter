import 'business.dart';
import 'gym.dart';
import 'models.dart';

extension VoiceActions on Sector {
 List<String> get operations=>[
   if(this!=Sector.gym)...['Add record','Edit record','Advance record','Collect balance','Edit details'],
   ...switch(this){
     Sector.gym=>['Add member','Edit profile','Check in','Check out','Collect fees','Renew 30 days','Change plan','Add event','Edit event','Add expense','Edit expense'],
     Sector.trading||Sector.grocery=>['Add product','Sell units','Restock','Set stock','Change price'],
     Sector.cleaning=>['Add job','Assign job','Complete job','Cancel job','Reassign'],
     Sector.construction=>['Add site','Update progress','Add workers','Material expense'],
     Sector.consultancy=>['Add case','Close case','Reassign','Set hours'],
     Sector.hotel=>['Add room','Guest check-in','Guest check-out','Room ready'],
   }
 ];
 String get example=>switch(this){
   Sector.gym=>'Change member 105’s trainer to Maya',
   Sector.grocery=>'Restock Rice by 12 units',
   Sector.trading=>'Sell 2 units of Gloves',
   Sector.construction=>'Update Marina Tower progress to 85 percent',
   Sector.hotel=>'Add a kitchen order for Table 9, two coffees, AED 24',
   Sector.cleaning=>'Add an office cleaning job for Atlas Foods with Sara',
   Sector.consultancy=>'Add a visa case for Palm Retail with Maya',
 };
}

class VoiceChange extends GymRequest{
 final Sector sector;
 final String action;
 final Map<String,dynamic> fields;
 VoiceChange(this.sector,this.action,String transcript,Map<String,dynamic> data,{bool ml=false}):
   fields=Map.unmodifiable(data),super(GymTopic.profile,transcript,malayalam:ml);
}
class Review {
 final VoiceChange request;
 final String title,details,reference;
 final DateTime created;
 final void Function(DateTime) _save;
 bool _closed=false;
 Review(this.request,this.title,this.details,this.reference,this.created,this._save);
 void cancel()=>_closed=true;
 void confirm(DateTime now){
   if(_closed)throw Exception('This review is closed.');
   _closed=true;
   if(dayKey(now)!=dayKey(created)||now.isBefore(created)||now.difference(created)>const Duration(minutes:5)){
     throw Exception('Review expired. Please repeat the request.');
   }
   _save(now);
 }
}
enum Decision { confirm,cancel,unclear }
Decision decisionFor(String input){
 final s=input.toLowerCase().trim().replaceAll(RegExp(r'[.!?,।]+$'),'').trim().replaceAll(RegExp(r'\s+'),' ');
 if(['confirm','confirm change','yes confirm','save it','സ്ഥിരീകരിക്കുക','സ്ഥിരീകരിക്കൂ','സ്ഥിരീകരിക്കുന്നു','കൺഫേം','കൺഫേം ചെയ്യൂ','കൺഫേം ചെയ്യുക','സേവ് ചെയ്യൂ'].contains(s))return Decision.confirm;
 if(['cancel','cancel change','no','discard','stop','വേണ്ട','റദ്ദാക്കുക','റദ്ദാക്കൂ','ക്യാൻസൽ','കാൻസൽ','വേണ്ടാ'].contains(s))return Decision.cancel;
 return Decision.unclear;
}
abstract interface class DecisionReader {Future<Decision> read(Attachment audio);}
