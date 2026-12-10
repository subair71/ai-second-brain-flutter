import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';
import '../lib/domain/club.dart';
import '../lib/domain/gym_workspace.dart';

String digest(String value)=>sha256.convert(utf8.encode(value)).toString();
String randomId(int size)=>base64Url.encode(List.generate(size,(_)=>Random.secure().nextInt(256))).replaceAll('=','');

class GymStore {
  final Database db;
  GymStore(this.db){
    db.execute('PRAGMA journal_mode=WAL');
    db.execute('PRAGMA busy_timeout=5000');
    db.execute('CREATE TABLE IF NOT EXISTS gyms(id TEXT PRIMARY KEY, credential TEXT UNIQUE NOT NULL, brand TEXT NOT NULL)');
    db.execute('CREATE TABLE IF NOT EXISTS events(gym TEXT NOT NULL, revision INTEGER NOT NULL, payload TEXT NOT NULL, PRIMARY KEY(gym,revision))');
  }
  String provision(String name,List<String> branches,int color){
    final brand=GymBrand(randomId(12),name,branches,color);
    final token=randomId(32);
    db.execute('INSERT INTO gyms VALUES(?,?,?)',[brand.id,digest(token),jsonEncode(brand.toJson())]);
    return token;
  }
  RowData? brandFor(String token){
    final row=db.select('SELECT brand FROM gyms WHERE credential=?',[digest(token)]);
    return row.isEmpty?null:jsonDecode(row.single['brand']);
  }
  List<dynamic> history(String gym)=>db.select('SELECT payload FROM events WHERE gym=? ORDER BY revision',[gym]).map((row)=>jsonDecode(row['payload'])).toList();
  RowData snapshot(RowData brand)=>{'brand':brand,'events':history(brand['id']),'now':clock().toIso8601String()};
  DateTime clock()=>DateTime.now().toUtc().add(const Duration(hours:4));
  void append(RowData brand,RowData body){
    db.execute('BEGIN IMMEDIATE');
    try {
      final events=history(brand['id']);
      if(body['revision']!=events.length)throw const HttpException('Refresh your gym and review the change again.');
      final now=clock();
      final gym=restoreGym(GymBrand.fromJson(brand),events,now);
      ensure(body['date']==gym.dt,'The business date changed. Refresh the gym.');
      final command=Map<String,dynamic>.from(body['command']);
      command['clock']=hh(now.hour*60+now.minute);
      gym.apply(command,'Owner');
      db.execute('INSERT INTO events VALUES(?,?,?)',[brand['id'],events.length+1,jsonEncode({'at':now.toIso8601String(),'command':command})]);
      db.execute('COMMIT');
    }catch(_){db.execute('ROLLBACK');rethrow;}
  }
}

Future<void> main(List<String> args)async{
  final store=GymStore(sqlite3.open(Platform.environment['GYM_DB']??'gyms.sqlite'));
  if(args.firstOrNull=='create'){
    if(args.length!=4)throw const FormatException('create "Gym name" "Main,North" 00695C');
    if(!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(args[3]))throw const FormatException('Use a six-digit brand color.');
    stdout.writeln(store.provision(args[1],args[2].split(',').map((s)=>s.trim()).toList(),0xff000000|int.parse(args[3],radix:16)));
    store.db.dispose();return;
  }
  final server=await HttpServer.bind(Platform.environment['GYM_HOST']??'127.0.0.1',int.parse(Platform.environment['PORT']??'8792'));
  await for(final req in server){serve(req,store);}
}

Future<void> serve(HttpRequest req,GymStore store)async{
  final res=req.response;
  res.headers.contentType=ContentType.json;
  res.headers.set('Cache-Control','no-store');
  void reply(int status,Object data){res.statusCode=status;res.write(jsonEncode(data));}
  try{
    final origin=Platform.environment['GYM_WEB_ORIGIN'];
    if(origin!=null && req.headers.value('origin')==origin){
      res.headers.set('Access-Control-Allow-Origin',origin);
      res.headers.set('Vary','Origin');
      if(req.method=='OPTIONS'){
        res.headers.set('Access-Control-Allow-Methods','GET, POST');
        res.headers.set('Access-Control-Allow-Headers','Authorization, Content-Type');
        res.statusCode=204;return;
      }
    }
    if(req.uri.path!='/v1/gym'){reply(404,{'error':'Unknown route.'});return;}
    final auth=req.headers.value('authorization')??'';
    final brand=auth.startsWith('Bearer ')?store.brandFor(auth.substring(7)):null;
    if(brand==null){reply(401,{'error':'Check your gym access key.'});return;}
    if(req.method=='GET'){reply(200,store.snapshot(brand));return;}
    if(req.method!='POST'){reply(405,{'error':'Unsupported method.'});return;}
    final bytes=<int>[];
    await for(final chunk in req){
      if(bytes.length+chunk.length>512000){reply(413,{'error':'Attachment too large.'});return;}
      bytes.addAll(chunk);
    }
    store.append(brand,jsonDecode(utf8.decode(bytes)));
    reply(200,store.snapshot(brand));
  }on HttpException catch(e){reply(409,{'error':e.message});}
   on FormatException catch(e){reply(400,{'error':e.message});}
   on TypeError {reply(400,{'error':'Invalid change.'});}
   catch(_){reply(500,{'error':'Unable to process gym data.'});}
  finally{await res.close();}
}
