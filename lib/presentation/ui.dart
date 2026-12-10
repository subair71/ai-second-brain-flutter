part of 'app.dart';

const purple=Color(0xff6340da),ink=Color(0xff201e38),muted=Color(0xff706e86),paper=Color(0xfff7f7fb),
 line=Color(0xffe7e6f1),lavender=Color(0xffede8ff),mint=Color(0xffdaf5ea),sky=Color(0xffe2efff),
 peach=Color(0xffffeadf),pink=Color(0xffffe4ef),white=Colors.white,red=Color(0xffba3347);
const night=LinearGradient(begin:Alignment.topRight,end:Alignment.bottomLeft,colors:[Color(0xff493580),Color(0xff252145),Color(0xff15132d)]);
const day=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xffeeebff),Color(0xfff8f8fc),paper],stops:[0,.32,1]);
String clock(DateTime t)=>DateFormat('h:mm a').format(t);
String stamp(DateTime t)=>DateFormat('d MMM  ·  h:mm a').format(t);
Widget gap([double size=16])=>SizedBox(height:size);
Widget wide([double size=11])=>SizedBox(width:size);
Widget icon(String name,[double size=21,Color color=ink])=>SvgPicture.asset('assets/icons/$name.svg',height:size,width:size,
 colorFilter:ColorFilter.mode(color,BlendMode.srcIn));
Widget orb(double size)=>RepaintBoundary(child:Image.asset('assets/orb.png',height:size,width:size,fit:BoxFit.contain,filterQuality:FilterQuality.medium));
Widget txt(String t,{double size=15,Color color=ink,bool bold=false,bool center=false,int? lines,double? spacing})=>
 Text(t,maxLines:lines,overflow:lines==null?null:TextOverflow.ellipsis,textAlign:center?TextAlign.center:TextAlign.start,
 style:TextStyle(fontSize:size,color:color,fontWeight:bold?FontWeight.w600:FontWeight.w400,letterSpacing:spacing??(size>=22 ? -0.85 : -0.1),height:size>=22?1.18:1.45));
Widget title(String t,{bool center=false,Color color=ink})=>txt(t,size:32,bold:true,color:color,center:center,spacing:-1.45);
Widget accent(String t,String tail,{bool dark=false,bool center=false})=>Text.rich(TextSpan(text:t,children:[
 TextSpan(text:tail,style:TextStyle(fontFamily:'serif',fontStyle:FontStyle.italic,color:dark?const Color(0xffd4bcff):purple,fontWeight:FontWeight.w400))]),
 textAlign:center?TextAlign.center:TextAlign.start,style:TextStyle(color:dark?white:ink,fontSize:32,height:1.13,fontWeight:FontWeight.w600,letterSpacing:-1.35));
Widget desc(String t,{bool center=false,bool dark=false})=>txt(t,center:center,color:dark?const Color(0xffddd7f3):muted);
Widget small(String t)=>txt(t,size:13,color:muted);
Widget label(String t)=>Padding(padding:const EdgeInsets.only(top:21,bottom:10),child:txt(t.toUpperCase(),size:11,bold:true,spacing:1.4,color:muted));
Widget col(List<Widget> children,{bool center=false})=>Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:center?CrossAxisAlignment.center:CrossAxisAlignment.stretch,children:children);
Widget between(Widget left,Widget right)=>Row(children:[Expanded(child:left),wide(8),right]);
Widget press(Widget child,VoidCallback? tap)=>tap==null?child:Semantics(button:true,child:GestureDetector(behavior:HitTestBehavior.opaque,onTap:tap,child:child));
Widget circle(String glyph,VoidCallback tap,{bool dark=false})=>press(Container(width:43,height:43,
 decoration:BoxDecoration(shape:BoxShape.circle,color:dark?Colors.white12:white,border:Border.all(color:dark?Colors.white24:line)),
 alignment:Alignment.center,child:icon(glyph,21,dark?white:ink)),tap);
Widget top(String t,{VoidCallback? onBack,Widget? right,bool dark=false})=>Padding(padding:const EdgeInsets.only(bottom:20),child:Row(children:[
 circle('ChevronLeft',onBack??()=>back(),dark:dark),Expanded(child:txt(t,bold:true,size:16,color:dark?white:ink,center:true)),right??wide(43)]));
Widget action(String t,VoidCallback tap,{Color color=purple})=>press(Padding(padding:const EdgeInsets.symmetric(vertical:8),child:txt(t,bold:true,size:13,color:color,center:true)),tap);
Widget head(String t,[Widget? right])=>Padding(padding:const EdgeInsets.only(top:19,bottom:10),child:between(txt(t,bold:true,size:18),right??const SizedBox.shrink()));
Widget button(String t,VoidCallback? tap,{String? icon,bool light=false,bool danger=false})=>Opacity(opacity:tap==null ? 0.48 : 1.0,child:Material(
 color:Colors.transparent,child:Ink(decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),border:light?Border.all(color:line):null,
 color:light?white:danger?red:null,gradient:light||danger?null:const LinearGradient(colors:[Color(0xff7850ed),Color(0xff5834c4)])),
 child:InkWell(onTap:tap,borderRadius:BorderRadius.circular(18),child:ConstrainedBox(constraints:const BoxConstraints(minHeight:55),
 child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[if(icon!=null)...[glyph(icon,light?ink:white),wide()],
 Flexible(child:txt(t,size:16,bold:true,color:light?ink:white,center:true))]))))));
Widget glyph(String name,Color color)=>icon(name,20,color);
Widget card(Widget child,{double padding=17,Color color=white,Color border=line})=>Container(padding:EdgeInsets.all(padding),
 decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(22),border:Border.all(color:border)),child:child);
Widget rows(List<Widget> items)=>card(Padding(padding:const EdgeInsets.symmetric(horizontal:15),child:col([
 for(var i=0;i<items.length;i++)...[if(i!=0)const Divider(height:1,color:line),items[i]]])),padding:0);
Widget tile(String name,[Color color=lavender])=>Container(width:42,height:42,alignment:Alignment.center,
 decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(15)),
 child:icon(name,21,color==mint?const Color(0xff157e68):color==peach?const Color(0xffb34d25):color==sky?const Color(0xff2666ae):purple));
Widget item(String name,String t,String subtitle,VoidCallback? tap,{Color color=lavender,Widget? end,Widget? leading})=>
 press(ConstrainedBox(constraints:const BoxConstraints(minHeight:67),child:Padding(padding:const EdgeInsets.symmetric(vertical:11),
 child:Row(children:[if(leading!=null||name.isNotEmpty)...[leading??tile(name,color),wide()],
 Expanded(child:col([txt(t,bold:true,lines:2),if(subtitle.isNotEmpty)...[gap(2),txt(subtitle,size:12.5,color:muted,lines:2)]])),
 if(end!=null||tap!=null)...[wide(6),end??icon('ChevronRight',17,muted)]]))),tap);
Widget tick(bool on)=>Container(width:23,height:23,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,
 color:on?purple:white,border:Border.all(color:on?purple:const Color(0xffcac7dc))),child:on?icon('Check',15,white):null);
Widget toggle(WidgetRef ref,String key,String name,String t,bool initial,{String subtitle='',Color color=lavender}){
 final p=toggleProvider('$key|${initial?1:0}');final on=ref.watch(p);
 return item(name,t,subtitle,()=>ref.read(p.notifier).state=!on,color:color,
 end:Switch(value:on,activeTrackColor:purple,onChanged:(v)=>ref.read(p.notifier).state=v));
}
bool checked(WidgetRef ref,String key,bool initial)=>ref.read(toggleProvider('$key|${initial?1:0}'));
Widget chip(String t,{VoidCallback? tap,bool active=false})=>press(Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:9),
 decoration:BoxDecoration(color:active?ink:white,border:Border.all(color:active?ink:line),borderRadius:BorderRadius.circular(25)),
 child:txt(t,size:13,bold:true,color:active?white:ink)),tap);
Widget tag(String t)=>Align(alignment:Alignment.centerLeft,child:Container(decoration:BoxDecoration(color:lavender,borderRadius:BorderRadius.circular(16)),
 padding:const EdgeInsets.symmetric(horizontal:11,vertical:5),child:txt(t,color:purple,bold:true,size:12)));
Widget hint(String t,[String name='Info'])=>card(Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
 icon(name,19,purple),wide(9),Expanded(child:txt(t,color:const Color(0xff514287),size:14))]),color:lavender,border:lavender,padding:15);
Widget banner(List<Widget> contents,{double size=163,VoidCallback? tap})=>press(Container(
 decoration:BoxDecoration(gradient:night,borderRadius:BorderRadius.circular(25)),clipBehavior:Clip.antiAlias,
 child:Stack(children:[Positioned(right:-24,top:-5,child:orb(size)),Padding(padding:const EdgeInsets.all(21),child:col(contents))])),tap);
Widget field(TextEditingController c,String placeholder,{int lines=1,TextInputType? type,String? prefix,bool secret=false,ValueChanged<String>? changed})=>
 TextField(controller:c,maxLines:lines,obscureText:secret,keyboardType:type,onChanged:changed,
 decoration:InputDecoration(hintText:placeholder,filled:true,fillColor:white,prefixIcon:prefix==null?null:Padding(padding:const EdgeInsets.all(14),child:icon(prefix,20)),
 contentPadding:const EdgeInsets.all(16),enabledBorder:OutlineInputBorder(borderSide:const BorderSide(color:line),borderRadius:BorderRadius.circular(16)),
 focusedBorder:OutlineInputBorder(borderSide:const BorderSide(color:purple),borderRadius:BorderRadius.circular(16))));
Widget tabs(String a,String b,bool second,VoidCallback left,VoidCallback right)=>Container(padding:const EdgeInsets.all(4),
 decoration:BoxDecoration(color:const Color(0xffeae9f3),borderRadius:BorderRadius.circular(16)),
 child:Row(children:[for(final i in [false,true])Expanded(child:press(Container(padding:const EdgeInsets.symmetric(vertical:10),
 decoration:BoxDecoration(color:i==second?white:null,borderRadius:BorderRadius.circular(12)),
 child:txt(i?b:a,size:14,bold:true,center:true,color:i==second?ink:muted)),i?right:left))]));
Widget nav(int active)=>Container(padding:const EdgeInsets.fromLTRB(10,11,10,12),decoration:const BoxDecoration(color:white,border:Border(top:BorderSide(color:line))),
 child:SafeArea(top:false,child:Row(children:[for(final n in [(9,'House','Home'),(21,'Layers','Memories'),(12,'Plus',''),(29,'Sparkles','Ask AI'),(33,'Bell','Reminders')])
 Expanded(child:press(n.$1==12?Center(heightFactor:1,child:Container(width:54,height:54,alignment:Alignment.center,decoration:BoxDecoration(color:purple,borderRadius:BorderRadius.circular(20)),
 child:icon('Plus',25,white))):col([icon(n.$2,23,active==n.$1?purple:muted),gap(4),FittedBox(fit:BoxFit.scaleDown,child:txt(n.$3,size:11,color:active==n.$1?purple:muted,bold:active==n.$1))],center:true),()=>go(n.$1)))])));
Widget frame(List<Widget> body,{int rowCount=0,IndexedWidgetBuilder? rowBuilder,Widget? bottom,int? tab,bool dark=false})=>AnnotatedRegion<SystemUiOverlayStyle>(
 value:dark?SystemUiOverlayStyle.light:SystemUiOverlayStyle.dark,child:Scaffold(backgroundColor:dark?ink:paper,
 bottomNavigationBar:tab==null?null:nav(tab),body:Container(decoration:BoxDecoration(gradient:dark?night:day),
 child:SafeArea(bottom:tab==null,child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),child:Column(children:[
 Expanded(child:ListView.builder(padding:const EdgeInsets.fromLTRB(22,16,22,22),itemCount:body.length+rowCount,itemBuilder:(context,i)=>i<body.length?body[i]:rowBuilder!(context,i-body.length))),
 if(bottom!=null)Padding(padding:const EdgeInsets.fromLTRB(22,6,22,20),child:bottom)])))))));
Widget wave([int count=35])=>SizedBox(height:48,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
 for(var i=0;i<count;i++)Flexible(child:Container(width:3,height:5+40*(math.sin(i*.88)*math.cos(i*.22)).abs(),
 margin:const EdgeInsets.symmetric(horizontal:1.5),decoration:BoxDecoration(color:const Color(0xff8563ed),borderRadius:BorderRadius.circular(8))))]));
Widget memoryRow(Memory m)=>item(switch(m.type){'PDF'=>'FileText','Voice'=>'Mic','Image'=>'Image',_=>'PenLine'},
 m.title,'${m.type}  ·  ${stamp(m.created)}',()=>go(24,m),color:m.type=='PDF'?sky:m.type=='Image'?peach:lavender);
Widget taskRow(WidgetRef ref,Reminder t)=>item('',t.title,stamp(t.due),()=>openTask(t),
 leading:press(tick(t.done),()=>run(ref,()=>ref.read(workspaceProvider.notifier).toggle(t.id))));

class CodeEntry extends HookConsumerWidget {
  final TextEditingController controller;
  const CodeEntry(this.controller);
  @override Widget build(BuildContext context,WidgetRef ref){
    useListenable(controller);
    final digits=controller.text;
    return Stack(alignment:Alignment.center,children:[
      Row(children:[for(var i=0;i<6;i++)Expanded(child:Container(
        margin:const EdgeInsets.symmetric(horizontal:3),height:62,alignment:Alignment.center,
        decoration:BoxDecoration(color:white,borderRadius:BorderRadius.circular(14),border:Border.all(color:digits.length==i?purple:const Color(0xffc9bef5))),
        child:txt(i<digits.length?digits[i]:'',size:24)))]),
      Positioned.fill(child:TextField(controller:controller,keyboardType:TextInputType.number,
        autofillHints:const [AutofillHints.oneTimeCode],showCursor:false,enableInteractiveSelection:false,
        style:const TextStyle(color:Colors.transparent),inputFormatters:[FilteringTextInputFormatter.digitsOnly,LengthLimitingTextInputFormatter(6)],
        decoration:const InputDecoration(border:InputBorder.none,contentPadding:EdgeInsets.all(15))))
    ]);
  }
}
