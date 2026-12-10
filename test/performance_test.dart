import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/data/desk.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/gym.dart';

class CountedGym extends DemoGym {
  int queries=0;
  @override List<DeskRow> list(DateTime day,{Measure? module,String search='',GymTopic? memberQueue}){
    queries++;
    return super.list(day,module:module,search:search,memberQueue:memberQueue);
  }
}

void main(){
  test('Search and queues reuse their snapshot until a committed desk action',(){
    final gym=CountedGym();
    final container=ProviderContainer(overrides:[deskProvider(Sector.gym).overrideWithValue(gym)]);
    addTearDown((){container.dispose();gym.close();});
    const DeskScope scope=(sector:Sector.gym,module:null,day:'2026-12-08',register:'members');
    final sub=container.listen(deskRecords(scope),(a,b){});
    final rows=sub.read();
    expect(rows,hasLength(500));
    for(final text in ['#105','Muhammad Shafeeq','000-555-0105']){
      expect(filterDeskRecords(scope,rows,text).single['id'],105);
    }
    final date=DateTime.parse(scope.day);
    for(final queue in [GymTopic.inside,GymTopic.dues,GymTopic.expiring,GymTopic.expired]){
      final filtered=filterDeskRecords(scope,rows,'',queue:queue);
      expect(filtered,isNotEmpty);
      expect(filtered.length,lessThan(rows.length));
    }
    gym.apply(date,'Add member',name:'New demo',note:'0002299',preview:true);
    expect(identical(sub.read(),rows),isTrue);
    expect(gym.queries,1);
    gym.apply(date,'Add member',name:'New demo',note:'0002299');
    final updated=sub.read();
    expect(updated,hasLength(501));
    expect(filterDeskRecords(scope,updated,'New demo',queue:GymTopic.dues).single['due'],150);
    expect(gym.queries,2);
    sub.close();
  });
  test('Write examples are not mistaken for offline reports',(){
    for(final command in ['Change member 105’s trainer to Maya','Restock Rice by 12 units',
      'ട്രെയിനറെ മാറ്റൂ','Check in #105','Please check out member #105']){
      expect(isWriteCommand(command),isTrue);
    }
    expect(isWriteCommand('Who checked in today?'),isFalse);
  });
}
