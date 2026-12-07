import 'package:flutter_tts/flutter_tts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/gym.dart';
import '../domain/models.dart';

class GymSpeaker{
 final _tts=FlutterTts();
 Future<void> speak(GymReport r)async{
   await _tts.stop();
   await _tts.setLanguage(r.request.malayalam?'ml-IN':'en-IN');
   await _tts.setSpeechRate(0.46);
   await _tts.speak(r.reply);
 }
 Future<void> stop()async{try{await _tts.stop();}catch(_){}}
}
Future<Attachment> gymPdf(GymReport r)async{
 final doc=pw.Document();
 final purple=PdfColor.fromHex('#6340DA');
 final ink=PdfColor.fromHex('#221E3D');
 doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(38),build:(_)=>pw.Column(
  crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[
    pw.Text('GYM ASSISTANT    /    DEMO DATA',style:pw.TextStyle(color:purple,fontWeight:pw.FontWeight.bold,fontSize:11)),
    pw.SizedBox(height:16),
    pw.Text(r.request.topic.title,style:pw.TextStyle(color:ink,fontSize:28,fontWeight:pw.FontWeight.bold)),
    pw.SizedBox(height:8),pw.Text('${r.date}    |    20:30 snapshot    |    ${r.rows.length} entries'),
    pw.SizedBox(height:20),
    pw.Container(color:ink,padding:const pw.EdgeInsets.all(14),child:pw.Text('Summary     ${r.metric}',style:pw.TextStyle(color:PdfColors.white,fontSize:16))),
    for(final e in r.rows.asMap().entries)pw.Container(padding:const pw.EdgeInsets.all(12),color:e.key.isEven?PdfColor.fromHex('#F2F0FC'):PdfColors.white,
     child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[pw.Text(e.value.label),pw.Text(e.value.value)])),
    pw.Spacer(),pw.Divider(),pw.Text('Second Brain   /   Fictional records for demonstration only. All times are local.',style:pw.TextStyle(fontSize:9,color:ink))
  ])));
 return Attachment('gym-${r.request.topic.name}-${r.date}.pdf','application/pdf',await doc.save());
}
