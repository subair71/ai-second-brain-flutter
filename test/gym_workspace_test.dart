import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import '../server/gym.dart';

void main(){
  test('Gym credentials isolate records and stale device writes fail',(){
    final sqlite=sqlite3.openInMemory();addTearDown(sqlite.dispose);
    final store=GymStore(sqlite);
    final a=store.brandFor(store.provision('North gym',['North'],0xff234567))!;
    final b=store.brandFor(store.provision('South gym',['South'],0xff678901))!;
    expect(store.brandFor('unknown'),isNull);
    final change={'revision':0,'date':store.clock().toIso8601String().substring(0,10),'command':{'op':'Add member','name':'Alex','phone':'1234567','plan':'Basic','branch':1}};
    store.append(a,change);
    expect(store.snapshot(a)['events'],hasLength(1));
    expect(store.snapshot(b)['events'],isEmpty);
    expect(()=>store.append(a,change),throwsA(anything));
    expect(()=>store.append(b,{...change,'command':{...change['command'] as Map,'branch':2}}),throwsFormatException);
  });
}
