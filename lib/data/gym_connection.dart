import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../domain/club.dart';
import '../domain/gym_workspace.dart';

class GymConnection {
  final String url, token;
  final GymBrand? local;
  const GymConnection({this.url='',this.token='',this.local});
  bool get remote=>url.isNotEmpty;
  RowData toJson()=>{'url':url,'token':token,'local':local?.toJson()};
  factory GymConnection.fromJson(RowData json)=>GymConnection(url:json['url'],token:json['token'],
      local:json['local']==null?null:GymBrand.fromJson(json['local']));
  Future<RowData> fetch([RowData? change])async{
    final origin=Uri.tryParse(url.trim());
    ensure(origin!=null && origin.scheme=='https' && origin.host.isNotEmpty &&
        origin.userInfo.isEmpty && !origin.hasQuery && !origin.hasFragment,'Enter the HTTPS address of your gym server.');
    final request=http.Request(change==null?'GET':'POST',origin!.resolve('/v1/gym'))
      ..followRedirects=false
      ..headers.addAll({'Authorization':'Bearer ${token.trim()}','Content-Type':'application/json'});
    if(change!=null)request.body=jsonEncode(change);
    final client=http.Client();
    try{
      final response=await client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds:30));
      if(response.statusCode==409)throw const GymConflict();
      if(response.statusCode!=200)throw FormatException(response.statusCode==401?'Invalid gym access key.':'Gym server returned ${response.statusCode}.');
      return jsonDecode(utf8.decode(response.bodyBytes)) as RowData;
    }finally{client.close();}
  }
}
class GymConflict implements Exception{const GymConflict();}
final connectionProvider=StateProvider<GymConnection?>((ref)=>null);
class SavedGym {
  static const vault=FlutterSecureStorage();
  static const slot='bilvok-gym-connection-v1';
  static Future<GymConnection?> read()async{
    final raw=await vault.read(key:slot);
    return raw==null?null:GymConnection.fromJson(jsonDecode(raw));
  }
  static Future<void> save(GymConnection value)=>vault.write(key:slot,value:jsonEncode(value.toJson()));
  static Future<void> forget()=>vault.delete(key:slot);
}
