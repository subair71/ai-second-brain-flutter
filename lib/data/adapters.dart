import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show Purchases, PurchasesConfiguration, CustomerInfo, Package;
import '../domain/models.dart';

class DeviceStore implements Store {
  final FlutterSecureStorage vault;
  DeviceStore(this.vault);
  final cipher=AesGcm.with256bits();
  late final Future<SecretKey> key=_openKey();
  Future<SecretKey> _openKey()async{
    final cached=await vault.read(key:'brain_key_v1');
    if(cached!=null)return SecretKey(base64Decode(cached));
    final fresh=await cipher.newSecretKey();
    await vault.write(key:'brain_key_v1',value:base64Encode(await fresh.extractBytes()));
    return fresh;
  }
  Future<Directory> dir()async{
    final root=await getApplicationSupportDirectory();
    return Directory('${root.path}/brain').create(recursive:true);
  }
  Future<File> file(String id)async{
    if(!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id))throw Exception('Invalid local identifier');
    return File('${(await dir()).path}/$id');
  }
  Future<void> put(String id,List<int> bytes)async{
    final box=await cipher.encrypt(bytes,secretKey:await key);
    final target=await file(id);
    final tmp=File('${target.path}.tmp');
    await tmp.writeAsBytes(box.concatenation(),flush:true);
    await tmp.rename(target.path);
  }
  Future<Uint8List> bytes(String id)async{
    final raw=await (await file(id)).readAsBytes();
    final box=SecretBox.fromConcatenation(raw,nonceLength:12,macLength:16);
    return Uint8List.fromList(await cipher.decrypt(box,secretKey:await key));
  }
  @override Future<Workspace> read()async{
    if(!await (await file('workspace')).exists())return const Workspace();
    return Workspace.from(jsonDecode(utf8.decode(await bytes('workspace'))));
  }
  @override Future<void> write(Workspace state)=>put('workspace',utf8.encode(jsonEncode(state.json)));
  @override Future<String> attach(Attachment f)async{
    final id='file_${newId()}';
    await put(id,utf8.encode(jsonEncode([f.name,f.mime,base64Encode(f.bytes)])));
    return id;
  }
  @override Future<Attachment> load(String path)async{
    final list=jsonDecode(utf8.decode(await bytes(path))) as List;
    return Attachment(list[0],list[1],base64Decode(list[2]));
  }
  @override Future<void> remove(String path)async{
    if(!path.startsWith('file_'))return;
    final f=await file(path);if(await f.exists())await f.delete();
  }
  @override Future<void> clear()async{
    await (await dir()).delete(recursive:true);
    await vault.delete(key:'brain_pair');
  }
}

Future<Json> post(String origin,String path,Json body,Map<String,String> headers)async{
  final base=Uri.tryParse(origin);
  if(base==null||base.scheme!='https'||base.host.isEmpty)throw Exception('Configure the private HTTPS endpoint first.');
  final c=HttpClient()..connectionTimeout=const Duration(seconds:12);
  try{
    final req=await c.postUrl(base.resolve(path));
    req.followRedirects=false;
    req.headers.contentType=ContentType.json;
    headers.forEach((k,v)=>req.headers.set(k,v));
    req.add(utf8.encode(jsonEncode(body)));
    final res=await req.close().timeout(const Duration(seconds:75));
    final text=await utf8.decodeStream(res);
    if(res.statusCode<200||res.statusCode>=300){
      throw Exception('Service returned ${res.statusCode}. Check access or try again.');
    }
    return text.isEmpty?{}:jsonDecode(text) as Json;
  }finally{c.close(force:true);}
}

class Gateway implements Intelligence {
  final FlutterSecureStorage vault;
  Gateway(this.vault);
  @override Future<Json> request(Json payload)async{
    final token=await vault.read(key:'brain_pair');
    if(token==null||token.isEmpty)throw Exception('Pair your Gemini server in Settings first.');
    return post(const String.fromEnvironment('BRAIN_SERVER'),'/api/gemini',payload,{'Authorization':'Bearer $token'});
  }
}

class EmailIdentity implements Identity {
  static const url=String.fromEnvironment('SUPABASE_URL');
  static const key=String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  Future<Json> send(String path,Json body){
    if(url.isEmpty||key.isEmpty)throw Exception('Email access is not configured. Use local mode.');
    return post(url,'/auth/v1/$path',body,{'apikey':key});
  }
  @override Future<void> sendCode(String email)async{
    if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email))throw Exception('Enter a valid email.');
    await send('otp',{'email':email,'create_user':true});
  }
  @override Future<void> verify(String email,String code)async{
    final v=await send('verify',{'email':email,'token':code,'type':'email'});
    if(v['access_token']==null)throw Exception('Code verification failed.');
  }
}

class StorePlans implements Plans {
  bool ready=false;
  Future<void> init()async{
    if(ready)return;
    final key=Platform.isIOS?const String.fromEnvironment('RC_IOS'):const String.fromEnvironment('RC_ANDROID');
    if(key.isEmpty)throw Exception('Store not configured. Prices shown are design examples.');
    await Purchases.configure(PurchasesConfiguration(key));
    ready=true;
  }
  Future<List<Package>> packages()async{
    await init();
    return (await Purchases.getOfferings()).current?.availablePackages??<Package>[];
  }
  String tier(CustomerInfo info){
    final active=info.entitlements.active;
    return active.containsKey('pro')?'Pro':active.containsKey('premium')?'Premium':'Free';
  }
  @override Future<Map<String,String>> prices()async=>{for(final p in await packages())p.identifier:p.storeProduct.priceString};
  @override Future<String> restore()async{await init();return tier(await Purchases.restorePurchases());}
  @override Future<String> purchase(String plan)async{
    final match=(await packages()).where((p)=>p.identifier==plan.toLowerCase()).firstOrNull;
    if(match==null)throw Exception('The selected package is not available.');
    await Purchases.purchasePackage(match);
    return tier(await Purchases.getCustomerInfo());
  }
}
