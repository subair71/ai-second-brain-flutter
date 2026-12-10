import 'package:flutter_tts/flutter_tts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/gym.dart';
import '../domain/business.dart';
import '../domain/models.dart';

class GymSpeaker{
 final _tts=FlutterTts();
 int _utterance=0;
 Future<void> speak(GymReport r)=>sayText(r.reply,r.request.malayalam);
 Future<void> sayText(String words,bool ml)=>speakLocale(words,ml?'ml-IN':'en-IN');
 Future<void> speakLocale(String words,String lang)async{
   final current=++_utterance;
   await _tts.stop();
   if(current!=_utterance)return;
   await _tts.awaitSpeakCompletion(true);
   await _tts.setLanguage(lang);
   await _tts.setSpeechRate(0.46);
   if(current!=_utterance)return;
   final result=await _tts.speak(words);
   if(current==_utterance&&result==0)throw StateError('Speech playback failed.');
 }
 Future<void> stop()async{
   _utterance++;
   try{await _tts.stop();}catch(_){}
 }
}
Future<Attachment> gymPdf(GymReport r)async{
 final doc=pw.Document();
 final purple=PdfColor.fromHex('#6340DA'),ink=PdfColor.fromHex('#221E3D');
 const per=19;
 final pages=r.rows.isEmpty?1:(r.rows.length/per).ceil();
 final validUntil=r.rows.where((e)=>e.label=='Valid until').firstOrNull?.value??r.date;
 for(int page=0;page<pages;page++){
   final index=page;
   final chunk=r.rows.skip(index*per).take(per).toList();
   doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(34),build:(_)=>pw.Column(
    crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[
     pw.Text('BILVOK AI    /    ${r.business.toUpperCase()}    /    SAMPLE DATABASE',style:pw.TextStyle(color:purple,fontWeight:pw.FontWeight.bold,fontSize:11)),
     pw.SizedBox(height:12),pw.Text(r.heading,style:pw.TextStyle(color:ink,fontSize:25,fontWeight:pw.FontWeight.bold)),
     pw.SizedBox(height:6),pw.Text('${r.date}    |    ${r.rows.length} rows'),
     pw.SizedBox(height:14),
     pw.Container(color:ink,padding:const pw.EdgeInsets.all(11),child:pw.Text('${r.caption}    /    ${r.metric}',style:pw.TextStyle(color:PdfColors.white,fontSize:14))),
     if(r.request.topic==GymTopic.pass)...[
       pw.SizedBox(height:22),
       pw.Center(child:pw.BarcodeWidget(barcode:pw.Barcode.qrCode(),data:'BILVOK-DEMO|${r.branch?.name ?? 'dubaiMarina'}|${r.metric.split(" ").first}|$validUntil',width:140,height:140)),
       pw.SizedBox(height:22)],
     if(chunk.isEmpty)pw.Text('No matching records.'),
     for(final e in chunk.asMap().entries)pw.Container(padding:const pw.EdgeInsets.all(8),color:e.key.isEven?PdfColor.fromHex('#F2F0FC'):PdfColors.white,
       child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[
         pw.Expanded(child:pw.Text(e.value.label,style:const pw.TextStyle(fontSize:10))),
         pw.SizedBox(width:12),
         pw.Flexible(child:pw.Text(e.value.value,textAlign:pw.TextAlign.right,style:const pw.TextStyle(fontSize:10)))
       ])),
     pw.Spacer(),pw.Divider(),pw.Text('Fictional records only    /    Local time    /    Page ${index+1} of $pages',style:pw.TextStyle(fontSize:9,color:ink))
    ])));
 }
 return Attachment('${r.business}-${r.heading.replaceAll(' ','-')}-${r.date.replaceAll(" ","")}.pdf','application/pdf',await doc.save());
}
