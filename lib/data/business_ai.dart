import 'dart:convert';
import '../domain/business.dart';
import '../domain/gym.dart';
import '../domain/models.dart';
import 'business_store.dart';
import 'direct_gemini.dart';
import 'voice_ai.dart';

class BusinessPlanner implements GymInterpreter{
 final Sector sector;
 final Future<String?> Function() key;
 final GeminiSend send;
 BusinessPlanner(this.sector,this.key,{this.send=sendGemini});
 @override Future<GymRequest> understand(String text,Attachment? voice,GymRequest? previous)async{
   final prior=previous is WorkQuery&&previous.sector==sector?previous:null;
   final credential=await key();
   if(credential==null||credential.isEmpty){
     final q=voice==null?localWork(sector,text,prior):null;
     if(q!=null)return q;
     throw Exception('Add a Gemini key or try a sample report.');
   }
   final now=DateTime.now();
   final choices={for(final m in sector.reports)m.name:m.title};
   final catalog=switch(sector){
     Sector.hotel=>'Rooms Room 101 to Room 124, types Standard, Deluxe, Suite, Family. Occupancy as percent, available rooms are vacant. Use kitchen for food orders, tables for dining.',
     Sector.consultancy=>'Services: $advice. Consultants: ${cleaners.take(4).toList()}. Pending are scheduled cases.',
     Sector.grocery=>'Products: $groceries. Expiry means within seven days. Stock below 20 is low.',
     Sector.trading=>'Products: $products. Stock is end-of-day units. Low stock means below 20.',
     Sector.cleaning=>'Services: $services. Cleaners: $cleaners. Staff includes all on duty. Pending means scheduled.',
     _=>'Sites: $sites. Progress is end-of-day completion percent. Workers counts worker-days.'
   };
   Json pick(List<String> items)=>{'type':'STRING','enum':items};
   final fields={
     'measure':pick([...choices.keys,'repeat','unknown']),
     'period':pick('default today yesterday week lastWeek twoWeeks month lastMonth compare sixMonths year custom'.split(' ')),
     'group':pick(['none','day','month','client','item',if([Sector.cleaning,Sector.consultancy,Sector.hotel].contains(sector))'person']),
     'order':pick(['default','asc','desc']),
     for(final f in ['filter','start','end','transcript'])f:{'type':'STRING'},
     for(final f in ['ml','pdf','chart'])f:{'type':'BOOLEAN'},
     'limit':{'type':'INTEGER'}
   };
   final res=await send(DirectGemini.endpoint,{'x-goog-api-key':credential},{
     'systemInstruction':{'parts':[{'text':'''${changeRules(sector)}
Plan one request for a fictional ${sector.title} business, AED. Call queryBusiness for reports. Never supply SQL or numbers as answers. Transcribe exactly into transcript. ml true for Malayalam or Manglish. Data ${dayKey(historyStart(now))} through ${dayKey(now)}. year = rolling 12 months, month/week to date, compare previous vs current month grouped by month, custom ISO start and end inclusive. Options: ${jsonEncode(choices)}. sales = invoiced revenue, paid = receipts against invoices issued in range, dues = outstanding against those invoices, profit = sales minus recorded costs. $catalog. Clients: ${sector==Sector.construction?clients.take(6).toList():clients}. Register reports ${sector.registers.map((m)=>m.name).join(',')} list dated entries; filter by a single subject or stage, no grouping. For other reports filter is one exact English catalog name or reference ID, empty for all. Group item for products, services or projects, person for cleaners, client for customers, month/day for time series, none for detail. For rankings use group, order desc or asc, limit N, otherwise limit 0. Use pdf for PDF request, chart for charts. Previous context ${jsonEncode(prior?.context)}. Resolve follow-ups. repeat only for same query as PDF or chart. Unknown for other industries, unsupported filters, or unavailable facts.''' }]},
     'contents':[{'role':'user','parts':[if(voice==null){'text':text}else{'inlineData':{'mimeType':voice.mime,'data':base64Encode(voice.bytes)}}]}],
     'tools':[{'functionDeclarations':[changeTool(sector),{'name':'queryBusiness','description':'Read one local report','parameters':{'type':'OBJECT','properties':fields,'required':['measure','period','transcript','pdf','ml']}}]}],
     'toolConfig':{'functionCallingConfig':{'mode':'ANY','allowedFunctionNames':['queryBusiness','prepareChange']}}
   });
   try{
     final parts=res['candidates'][0]['content']['parts'] as List;
     final draft=parseChange(parts,sector,voice==null?text:'');
     if(draft!=null)return draft;
     final call=parts.map((p)=>p['functionCall']).singleWhere((v)=>v!=null&&v['name']=='queryBusiness');
     final a=call['args'] as Json;
     String get(String k,[String fallback=''])=>(a[k] as String?)?.trim().isNotEmpty==true?(a[k] as String).trim():fallback;
     final words=voice==null?text:get('transcript');
     if(words.isEmpty)throw const FormatException();
     final pdf=a['pdf']==true,ml=a['ml']==true,chart=a['chart']==true;
     if(get('measure')=='repeat'&&prior!=null)return prior.copy(words,pdf:pdf,ml:ml,chart:chart||prior.chart);
     final measure=sector.reports.singleWhere((m)=>m.name==get('measure'));
     return WorkQuery(sector,measure,words,filter:get('filter'),period:get('period','default'),start:get('start'),end:get('end'),group:get('group','none'),order:get('order','default'),limit:(a['limit'] as num?)?.toInt()??0,pdf:pdf,ml:ml,chart:chart);
   }catch(_){throw Exception('Try one ${sector.title} report, name and date range.');}
 }
}
