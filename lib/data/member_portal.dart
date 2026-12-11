import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

typedef MemberJson = Map<String, dynamic>;
String fitnessDay([DateTime? time]) => (time ?? DateTime.now())
    .toUtc()
    .add(const Duration(hours: 5, minutes: 30))
    .toIso8601String()
    .substring(0, 10);
String requestId() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
const gymDisplayName = String.fromEnvironment('GYM_NAME', defaultValue: 'Ultimate Fitness');
const _builtServer = String.fromEnvironment('GYM_SERVER');
const _builtCode = String.fromEnvironment('GYM_CODE');
const _builtIdentity = String.fromEnvironment('SUPABASE_URL');
const _builtKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _joinSlot = 'ultimate-fitness-enrollment-v1';
MemberJson _joined = {};
bool get fixedGymBuild => _builtServer.isNotEmpty;
String get gymServer => fixedGymBuild ? _builtServer : _joined['server'] ?? '';
String get gymCode => fixedGymBuild ? _builtCode : _joined['gym'] ?? '';
String get identityUrl => fixedGymBuild ? _builtIdentity : _joined['identity'] ?? '';
String get identityKey => fixedGymBuild ? _builtKey : _joined['publishable'] ?? '';
String get joinedName => _joined['name'] ?? gymDisplayName;

Future<void> restoreEnrollment() async {
  if(fixedGymBuild)return;
  final raw=(await SharedPreferences.getInstance()).getString(_joinSlot);
  _joined=raw==null?{}:jsonDecode(raw) as MemberJson;
}

Future<MemberJson> resolveGymInvite(String input) async {
  final link=Uri.tryParse(input.trim());
  if(link==null||link.scheme!='https'||link.host.isEmpty||link.userInfo.isNotEmpty||link.hasQuery||link.hasFragment||
      link.pathSegments.length!=2||link.pathSegments.first!='join'||!RegExp(r'^[a-z0-9]{12}$').hasMatch(link.pathSegments.last)){
    throw const FormatException('Enter the HTTPS /join/ link supplied by your gym.');
  }
  final client=http.Client();
  try{
    final request=http.Request('GET',link.resolve('/v2/join/${link.pathSegments.last}'))..followRedirects=false;
    final response=await client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds:12));
    if(response.statusCode!=200)throw const FormatException('This gym invitation is unavailable. Check the link with your gym.');
    final info=jsonDecode(utf8.decode(response.bodyBytes)) as MemberJson;
    final id=Uri.tryParse(info['identity']?.toString()??'');
    if(info['gym']!=link.pathSegments.last||id==null||id.scheme!='https'||id.host.isEmpty||id.userInfo.isNotEmpty||
       !RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(info['publishable']?.toString()??'')||info['name'] is! String){
      throw const FormatException('The gym returned an invalid sign-in configuration.');
    }
    return {'server':link.origin,'gym':info['gym'],'identity':id.origin,'publishable':info['publishable'],'name':info['name']};
  }finally{client.close();}
}

Future<void> saveEnrollment(MemberJson info) async {
  if(fixedGymBuild||_joined.isNotEmpty)throw const FormatException('Disconnect the current gym first.');
  _joined=info;
  try{
    await initGymIdentity();
    await sb.Supabase.instance.client.auth.signOut(scope:sb.SignOutScope.local);
    if(!await (await SharedPreferences.getInstance()).setString(_joinSlot,jsonEncode(info)))throw const FormatException('Could not save this gym.');
  }catch(_){await forgetEnrollment();rethrow;}
}

Future<void> forgetEnrollment() async {
  if(fixedGymBuild)return;
  if(_identityReady!=null){
    try{await _identityReady;}catch(_){}
    if(_identityInitialized){
      try{await sb.Supabase.instance.client.auth.signOut(scope:sb.SignOutScope.local);}
      finally{await sb.Supabase.instance.dispose();}
    }
  }
  _identityReady=null;_identityInitialized=false;
  await (await SharedPreferences.getInstance()).remove(_joinSlot);_joined={};
}
bool get liveGymConfigured =>
    gymServer.startsWith('https://') &&
    gymCode.isNotEmpty &&
    identityUrl.startsWith('https://') &&
    identityKey.isNotEmpty;
bool _identityInitialized=false;
bool get gymIdentityInitialized => _identityInitialized;
Future<void>? _identityReady;
Future<void> initGymIdentity() => _identityReady ??= sb.Supabase.initialize(
  url: identityUrl,
  anonKey: identityKey,
).then<void>((_) {_identityInitialized=true;}).catchError((Object e){_identityReady=null;throw e;});

class MemberPortal extends ChangeNotifier {
  final bool sample;
  MemberPortal(this.sample);
  MemberJson data = {}, catalog = {}, brand = {};
  List leaderboard = [];
  int crowd = 0, revision = 0;
  bool busy = false;
  String _token = '';
  String role = 'member';
  String get ownerSession => role == 'owner' && !sample ? _token : '';
  static const slot = 'ironpulse-preview-member-v1';
  String get today => fitnessDay();
  List<MemberJson> records(String k) =>
      (data[k] as List? ?? []).cast<MemberJson>();
  List<MemberJson> items(String k) =>
      (catalog[k] as List? ?? []).cast<MemberJson>();
  Future<MemberJson> _api(
    String route, {
    MemberJson? body,
    String? token,
    bool retry = true,
  }) async {
    final uri = Uri.parse(gymServer).resolve(route);
    if (uri.scheme != 'https')
      throw const FormatException('Configure an HTTPS gym server.');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${token ?? _token}',
    };
    final value =
        await (body == null
                ? http.get(uri, headers: headers)
                : http.post(uri, headers: headers, body: jsonEncode(body)))
            .timeout(const Duration(seconds: 25));
    MemberJson doc;
    try {
      doc = jsonDecode(utf8.decode(value.bodyBytes));
    } catch (_) {
      throw const FormatException('Gym service unavailable.');
    }
    if (value.statusCode >= 400) {
      if (value.statusCode == 401 &&
          retry &&
          token == null &&
          route != '/v2/logout' &&
          !sample) {
        await open();
        return _api(route, body: body, retry: false);
      }
      if (value.statusCode == 409 && route == '/v2/action') await refresh();
      throw FormatException(doc['error'] ?? 'Gym request failed.');
    }
    return doc;
  }

  void _load(MemberJson x) {
    role = x['role'] ?? 'member';
    data = x['state'];
    catalog = x['catalog'];
    brand = x['brand'];
    crowd = x['crowd'];
    revision = x['revision'];
    leaderboard = x['leaderboard'];
    notifyListeners();
  }

  Future<void> open() async {
    if (!sample) {
      await initGymIdentity();
      final auth = sb.Supabase.instance.client.auth.currentSession;
      if (auth == null) throw const FormatException('Sign in to your gym.');
      final x = await _api(
        '/v2/session',
        token: auth.accessToken,
        body: {'gym': gymCode},
      );
      _token = x['token'];
      _load(x);
      return;
    }
    brand = {
      'name': gymDisplayName,
      'id': 'sample',
      'branches': ['Kochi – Edappally', 'Kakkanad', 'Thrissur'],
    };
    catalog = jsonDecode(
      await rootBundle.loadString('assets/member_catalog.json'),
    );
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(slot);
    if (stored != null) {
      data = jsonDecode(stored);
    } else {
      final now = DateTime.now();
      String past(int n) => fitnessDay(now.subtract(Duration(days: n)));
      data = {
        'profileSet': true,
        'name': 'Subair K M',
        'id': 'UF-20431',
        'goal': 'Lose weight',
        'height': 172,
        'weight': 74.6,
        'plan': 'Gold',
        'expires': fitnessDay(now.add(const Duration(days: 42))),
        'pt': 2,
        'points': 1420,
        'challenge': true,
        'settings': {},
        'bookings': {
          'class|hiit|${fitnessDay(now.add(const Duration(days: 1)))}|19:30':
              'Booked',
        },
        'water': {today: 1750},
        'meals': [
          for (final m in items('meals').take(2)) {...m, 'day': today},
        ],
        'metrics': [
          for (final e in [
            (30, 78.0),
            (21, 77.2),
            (14, 76.0),
            (7, 75.4),
            (0, 74.6),
          ])
            {'day': past(e.$1), 'weight': e.$2, 'waist': 87, 'bodyFat': 21.4},
        ],
        'attendance': [
          for (final n in [14, 12, 10, 8, 6, 5, 4, 3, 2, 1])
            {
              'day': past(n),
              'at': '${past(n)}T00:42:00Z',
              'out': '${past(n)}T01:50:00Z',
            },
        ],
        'steps': 6812,
        'stepsDay': today,
        'sets': [
          {'name': 'Bench Press', 'day': past(3), 'kg': 80, 'reps': 5},
          {'name': 'Barbell Back Squat', 'day': past(5), 'kg': 120, 'reps': 5},
        ],
        'photos': [],
        'messages': [
          {
            'from': 'Coach',
            'text':
                'Great job on leg day yesterday! How are the knees feeling?',
          },
        ],
        'tickets': [],
        'notifications': [
          {'title': 'Your weekly plan is ready', 'read': false},
          {'title': 'Your next class starts tomorrow', 'read': false},
        ],
        'invoices': [
          {
            'id': 'UF-1001',
            'name': 'Gold · Quarterly',
            'day': past(48),
            'amount': 7646,
          },
        ],
        'cart': {},
      };
      await prefs.setString(slot, jsonEncode(data));
    }
    crowd = 38;
    leaderboard = [
      {'name': 'Rahul M', 'points': 2340},
      {'name': 'Fathima K', 'points': 2180},
      {'name': 'Vishnu P', 'points': 1950},
      {'name': data['name'], 'points': data['points']},
    ];
    notifyListeners();
  }

  Future<void> refresh() async {
    if (!sample) _load(await _api('/v2/member'));
  }

  Future<void> change(String op, [MemberJson args = const {}]) async {
    if (busy)
      throw const FormatException('Please wait for the current change.');
    busy = true;
    notifyListeners();
    try {
      if (!sample) {
        _load(
          await _api(
            '/v2/action',
            body: {
              ...args,
              'op': op,
              'revision': revision,
              'requestId': requestId(),
            },
          ),
        );
        return;
      }
      final d = jsonDecode(jsonEncode(data)) as MemberJson;
      switch (op) {
        case 'profile':
          d.addAll(args);
        case 'measure':
          d['metrics'].add({...args, 'day': today});
        case 'photo':
          if (d['photos'].length >= 12)
            throw const FormatException('Up to 12 photos.');
          d['photos'].add({...args, 'day': today});
        case 'water':
          d['water'][today] = min(
            10000,
            ((d['water'][today] ?? 0) as int) + 250,
          );
        case 'meal':
          if (!(d['meals'] as List).any(
            (m) => m['day'] == today && m['name'] == args['name'],
          ))
            d['meals'].add({
              ...items('meals').firstWhere((m) => m['name'] == args['name']),
              'day': today,
            });
        case 'set':
          d['sets'].add({...args, 'day': today});
        case 'branch':
          d['settings']['branch'] = args['value'];
        case 'settings':
          d['settings'][args['field']] = args['value'];
        case 'chat':
        case 'ticket':
          d[op == 'chat' ? 'messages' : 'tickets'].add({
            'from': 'You',
            'text': args['text'],
            'at': DateTime.now().toIso8601String(),
          });
        case 'steps':
          d['steps'] = args['value'];
          d['stepsDay'] = today;
        case 'rating':
          d['rating'] = args;
        case 'customWorkout':
          (d['customWorkouts'] ??= []).add(args);
        case 'renewal':
          d['autoRenew'] = args['enabled'] == true ? 'active' : 'off';
        case 'challenge':
          d['challenge'] = true;
        case 'read':
          for (final v in d['notifications']) {
            v['read'] = true;
          }
        case 'teamRole':
          d['sampleAccountRole'] = args['role'];
        case 'teamReply':
          d['messages'].add({'from':'Gym team','text':args['text']});
        case 'teamAnnouncement':
          d['notifications'].insert(0, {'title':args['text'],'read':false});
        case 'teamScan':
          final visit = (d['attendance'] as List).where((v)=>v['day']==today && v['out']==null).lastOrNull;
          final at = DateTime.now().toUtc().toIso8601String();
          if(visit != null){visit['out']=at;}else{d['attendance'].add({'day':today,'at':at});}
        case 'sampleCheckin':
          d['attendance'].add({
            'day': today,
            'at': DateTime.now().toUtc().toIso8601String(),
          });
        case 'guest':
          if (d['plan'] != 'Platinum')
            throw const FormatException('Included with Platinum.');
          d['guest'] = {
            'code': 'DEMO-${requestId().substring(0, 6)}',
            'day': today,
          };
        case 'freeze':
          d['frozen'] = d['frozen'] == true ? false : true;
        case 'book':
        case 'cancel':
          final pt = args['kind'] == 'pt';
          final cl = items('classes')
              .firstWhere((m) => m['id'] == args['item']);
          final slot = [
            pt ? 'pt' : 'class',
            pt ? cl['coach'] : cl['id'],
            args['day'],
            pt ? args['time'] : cl['time'],
          ].join('|');
          if (op == 'cancel') {
            if (d['bookings'].remove(slot) == 'Booked' && pt) d['pt']++;
          } else {
            if (d['frozen'] == true)
              throw const FormatException('Unfreeze membership to book.');
            if (d['bookings'][slot] != null)
              throw const FormatException('Already reserved.');
            if (pt && (d['pt'] as int) <= 0)
              throw const FormatException('No PT credits left.');
            d['bookings'][slot] = !pt && cl['id'] == 'hiit'
                ? 'Waitlist'
                : 'Booked';
            if (pt) d['pt']--;
          }
        case 'samplePurchase':
          d['invoices'].insert(0, {
            'id': 'DEMO-${requestId().substring(0, 6)}',
            'day': today,
            'name': args['item'],
            'amount': args['amount'],
          });
          if (args['kind'] == 'plan') {
            d['plan'] = args['item'];
            d['expires'] = fitnessDay(
              DateTime.now().add(Duration(days: 30 * (args['months'] as int))),
            );
            d['frozen'] = false;
            d['pt'] = args['item'] == 'Gold'
                ? 2
                : args['item'] == 'Platinum'
                ? 12
                : 0;
          }
        default:
          throw const FormatException('Unsupported action.');
      }
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(slot, jsonEncode(d)))
        throw const FormatException('Could not save changes.');
      data = d;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> claimOwner(String key) async {
    if (sample) throw const FormatException('Sign in to a connected gym.');
    _load(await _api('/v2/claim-owner', body: {'key':key}));
  }

  MemberJson sampleDesk() {
    if (!sample || role == 'member') throw const FormatException('Sample team role required.');
    final manages = role == 'owner' || role == 'admin';
      final visits = records('attendance').where((v) => v['day'] == today);
      return {
        'role':role,'checkins':visits.length,'inside':visits.where((v)=>v['out']==null).length,
        'classes': items('classes'),
        if(manages) 'members':[{'id':data['id'],'name':data['name'],'plan':data['plan'],
          'role':data['sampleAccountRole']??'member','messages':data['messages'],'tickets':data['tickets']}],
        if(role=='owner') 'revenue':records('invoices').fold<num>(0,(total,row)=>total+(row['amount'] as num)),
      };
  }

  Future<MemberJson> team(String action, {MemberJson? body}) async {
    if (!sample) return _api('/v2/team/$action', body:body);
    if (!['owner','admin','staff'].contains(role)) throw const FormatException('Team access required.');
    final manages = role == 'owner' || role == 'admin';
    if (action == 'desk') return sampleDesk();
    if(action=='scan'){
      if(body?['code']!='SAMPLE' && body?['code']!=await pass()) throw const FormatException('Use the current sample pass.');
      await change('teamScan');
      return {'name':data['name'],'status':records('attendance').last['out']==null?'Checked in':'Checked out'};
    }
    if(action=='role' && role=='owner'){await change('teamRole',body!);}
    else if(action=='reply' && manages){await change('teamReply',body!);}
    else if(action=='announce' && manages){await change('teamAnnouncement',body!);}
    else {throw const FormatException('This action requires a different role.');}
    return {'ok':true};
  }

  Future<String> pass() async => sample
      ? 'DEMO-${data['id']}-${DateTime.now().millisecondsSinceEpoch ~/ 30000}'
      : (await _api('/v2/pass', body: {}))['code'];
  Future<MemberJson> voice(
    String mime,
    String data,
    String question,
    String reply,
  ) => _api(
    '/v2/voice',
    body: {
      'mime': mime,
      'audio': data,
      'previousQuestion': question,
      'previousReply': reply,
    },
  );
  Future<String?> renewal(bool enabled) async {
    if (sample) {
      await change('renewal', {'enabled': enabled});
      return null;
    }
    final result = await _api('/v2/renewal', body: {'enabled': enabled});
    await refresh();
    return result['url'];
  }

  Future<String> checkout(MemberJson order) async =>
      (await _api('/v2/checkout', body: order))['url'];
  Future<void> logout() async {
    if (!sample) {
      await _api('/v2/logout', body: {});
      await sb.Supabase.instance.client.auth.signOut();
    }
  }
}
