import 'dart:convert';
import '../domain/gym.dart';
import '../domain/models.dart';
import 'direct_gemini.dart';
import 'voice_ai.dart';
import '../domain/business.dart';

class GeminiGym implements GymInterpreter{
 final Future<String?> Function() key;
 final GeminiSend send;
 GeminiGym(this.key,{this.send=sendGemini});
 @override Future<GymRequest> understand(String text,Attachment? voice,GymRequest? previous)async{
   if(voice==null&&text.trim().isNotEmpty){
     final looksLikeWrite=RegExp(r'\b(add|create|register|check\s*in|check\s*out|checkin|checkout|renew|collect|settle|change|edit|update)\b|പുതിയ|ചേർ|മാറ്റ|പുതുക്ക|അടയ്|ചെക്ക്',caseSensitive:false).hasMatch(text);
     if(!looksLikeWrite){
       final local=localGym(text,previous);
       if(local!=null)return local;
     }
   }
   final credential=await key();
   if(credential==null||credential.isEmpty){
     if(voice==null){
       final local=localGym(text,previous);
       if(local!=null)return local;
     }
     throw Exception('Add a Gemini key for voice or try a sample question.');
   }
   final choices=[for(final t in GymTopic.values)'${t.name} = ${t.title}'].join(', ');
   final today=DateTime.now();
   Json choice(String values)=>{'type':'STRING','enum':values.split(' ')};
   final fields=<String,dynamic>{
     'topic':choice('${GymTopic.values.map((t)=>t.name).join(" ")} repeat unknown'),
     'transcript':{'type':'STRING'},'pdf':{'type':'BOOLEAN'},'ml':{'type':'BOOLEAN'},'chart':{'type':'BOOLEAN'},
     'period':choice('default today yesterday week lastWeek twoWeeks month lastMonth compare sixMonths year twoYears nextWeek next7 custom'),
     'group':choice('none month day member trainer hour plan category'),
     'order':choice('default asc desc'),
     for(final k in ['member','trainer','start','end','plan','category','after','before'])k:{'type':'STRING'},
     for(final k in ['limit','minimum'])k:{'type':'INTEGER'}
   };
   final res=await send(DirectGemini.endpoint,{'x-goog-api-key':credential},{
     'systemInstruction':{'parts':[{'text':'''${changeRules(Sector.gym)}
You are the voice planner for a fictional gym, local date ${dayKey(today)}, weekday ${today.weekday} (Mon=1), data from ${dayKey(historyStart(today,months:gymHistoryMonths))} through today. For read requests call queryGym. Transcribe the user literally (Malayalam, English or mixed) into transcript. Set ml for Malayalam. Never generate SQL or invent results.
Available topics: $choices. Use unknown if a request needs missing data, unsupported filters or is unrelated. Use repeat for PDF or chart of the last report. Set pdf if asked for PDF and chart for graph. Previous query context: ${jsonEncode(previous?.context)}. Resolve follow-up pronouns to the same member; clear member for new gym-wide questions. For "his fees" choose fees, default period year. For a changed date only reuse the topic and filters. Never infer an ID from a count like 6 months. Use member as bare registration digits (even if spoken in Malayalam), exact Romanized full name, or empty for all. Use pass for a membership card or gym pass. Profile for identity, trainer or plan of one person. Use attendance for whether someone visited and how often, arrivals/departures for check-in/out, inside for still here, absent for no visits, ranking for most visits, trainers for most assigned active members, growth for new signups over months. Payments means revenue, dues unpaid, expenses costs, profit receipts minus costs. Group by month/day/hour/member/plan/trainer/category for aggregates, none for details. Group hour only for visits. Only use category for expenses (Salary, Rent, Supplies, Electricity), plan Basic/Plus. Use trainer for a coach's name. Time bounds after inclusive, before exclusive HH:mm for visits. minimum is minimum group count or money. Use limit for top N, order desc for highest, asc lowest. Default 0 for no limit/minimum and empty strings for unused filters. week = this Monday through today. month = this month to date. compare = last month vs current month. year = rolling 12 months. twoYears = rolling 24 months. For other dates use custom with ISO yyyy-MM-dd start and end, capped at today except upcoming renewals. Only current snapshot for active, members, expired, inside, profile and trainers. Do not interpret counts, dates or money as registration numbers.'''}]},
     'contents':[{'role':'user','parts':[
       if(voice!=null){'inlineData':{'mimeType':voice.mime,'data':base64Encode(voice.bytes)}}else{'text':text}
     ]}],
     'tools':[{'functionDeclarations':[changeTool(Sector.gym),{'name':'queryGym','description':'Run a filtered local gym report.','parameters':{'type':'OBJECT','properties':fields,'required':['topic','transcript','pdf','ml','period']}}]}],
     'toolConfig':{'functionCallingConfig':{'mode':'ANY','allowedFunctionNames':['queryGym','prepareChange']}}
   });
   try{
     final parts=res['candidates'][0]['content']['parts'] as List;
     final draft=parseChange(parts,Sector.gym,voice==null?text:'');
     if(draft!=null)return draft;
     final call=parts.map((p)=>p['functionCall']).singleWhere((v)=>v!=null&&v['name']=='queryGym');
     final obj=call['args'] as Json;
     String get(String k)=>(obj[k] as String? ??'').trim();
     final words=voice==null?text:get('transcript');
     if(words.isEmpty)throw const FormatException();
     final pdf=obj['pdf']==true,chart=obj['chart']==true,ml=obj['ml']==true;
     if(obj['topic']=='repeat'&&previous!=null)return previous.copy(words,pdf:pdf,ml:ml,chart:chart||previous.chart);
     final topic=GymTopic.values.firstWhere((t)=>t.name==obj['topic']);
     final inferred=localGym(words,previous);
     final usePrevious=RegExp(r'\b(he|she|his|her|their|him)\b|അയാ|ഇയാ|അവന|അവള|അദ്ദേഹ',caseSensitive:false).hasMatch(words);
     final member=get('member').isNotEmpty?get('member'):usePrevious?previous?.member??'':RegExp(r'#|number|നമ്പ|register|member',caseSensitive:false).hasMatch(words)?inferred?.member??'':'';
     if(usePrevious&&member.isEmpty)throw const FormatException();
     return GymRequest(topic,words,pdf:pdf,malayalam:ml,chart:chart,member:member,
       period:get('period').isEmpty?'default':get('period'),start:get('start'),end:get('end'),
       group:get('group'),order:get('order'),trainer:get('trainer'),plan:get('plan'),category:get('category'),
       after:get('after'),before:get('before'),limit:(obj['limit'] as num?)?.toInt()??0,minimum:(obj['minimum'] as num?)?.toInt()??0);
   }catch(_){throw Exception('No supported database query. Specify a member, report and time period.');}
 }
}
