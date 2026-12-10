import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const purple=Color(0xff6340da),ink=Color(0xff201e38),muted=Color(0xff706e86),paper=Color(0xfff7f7fb),
 line=Color(0xffe7e6f1),lavender=Color(0xffede8ff),mint=Color(0xffdaf5ea),sky=Color(0xffe2efff),
 peach=Color(0xffffeadf),pink=Color(0xffffe4ef),white=Colors.white,red=Color(0xffba3347);
const night=LinearGradient(begin:Alignment.topRight,end:Alignment.bottomLeft,colors:[Color(0xff493580),Color(0xff252145),Color(0xff15132d)]);
const day=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xffeeebff),Color(0xfff8f8fc),paper],stops:[0,.32,1]);

Widget gap([double size=16])=>SizedBox(height:size);
Widget wide([double size=11])=>SizedBox(width:size);
Widget icon(String name,[double size=21,Color color=ink])=>SvgPicture.asset('assets/icons/$name.svg',height:size,width:size,
 colorFilter:ColorFilter.mode(color,BlendMode.srcIn));
Widget orb(double size)=>RepaintBoundary(child:Image.asset('assets/orb.png',height:size,width:size,fit:BoxFit.contain,filterQuality:FilterQuality.medium));
Widget txt(String t,{double size=15,Color color=ink,bool bold=false,bool center=false,int? lines,double? spacing})=>
 Text(t,maxLines:lines,overflow:lines==null?null:TextOverflow.ellipsis,textAlign:center?TextAlign.center:TextAlign.start,
 style:TextStyle(fontSize:size,color:color,fontWeight:bold?FontWeight.w600:FontWeight.w400,letterSpacing:spacing??(size>=22 ? -0.85 : -0.1),height:size>=22?1.18:1.45));
Widget title(String t,{bool center=false,Color color=ink})=>txt(t,size:32,bold:true,color:color,center:center,spacing:-1.45);

Widget small(String t)=>txt(t,size:13,color:muted);

Widget col(List<Widget> children,{bool center=false})=>Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:center?CrossAxisAlignment.center:CrossAxisAlignment.stretch,children:children);
Widget between(Widget left,Widget right)=>Row(children:[Expanded(child:left),wide(8),right]);
Widget press(Widget child,VoidCallback? tap)=>tap==null?child:Semantics(button:true,child:GestureDetector(behavior:HitTestBehavior.opaque,onTap:tap,child:child));

Widget action(String t,VoidCallback tap,{Color color=purple})=>press(Padding(padding:const EdgeInsets.symmetric(vertical:8),child:txt(t,bold:true,size:13,color:color,center:true)),tap);

Widget button(String t,VoidCallback? tap,{String? icon,bool light=false,bool danger=false})=>Opacity(opacity:tap==null ? 0.48 : 1.0,child:Material(
 color:Colors.transparent,child:Ink(decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),border:light?Border.all(color:line):null,
 color:light?white:danger?red:null,gradient:light||danger?null:const LinearGradient(colors:[Color(0xff7850ed),Color(0xff5834c4)])),
 child:InkWell(onTap:tap,borderRadius:BorderRadius.circular(18),child:ConstrainedBox(constraints:const BoxConstraints(minHeight:55),
 child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[if(icon!=null)...[glyph(icon,light?ink:white),wide()],
 Flexible(child:txt(t,size:16,bold:true,color:light?ink:white,center:true))]))))));
Widget glyph(String name,Color color)=>icon(name,20,color);
