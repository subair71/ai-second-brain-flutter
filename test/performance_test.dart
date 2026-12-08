import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/data/gym_demo.dart';
import 'package:second_brain/data/desk.dart';
import 'package:second_brain/domain/business.dart';

class CountedGym extends DemoGym {
 int queries=0;
 @override List<DeskRow> list(DateTime day,{Measure? module,String search=''}){
   queries++;
   return super.list(day,module:module,search:search);
 }
}
void main(){
 test('Repeated filters reuse one snapshot and refresh on invalidation',(){
   final gym=CountedGym();
   final container=ProviderContainer(overrides:[deskProvider(Sector.gym).overrideWithValue(gym)]);
   addTearDown((){container.dispose();gym.close();});
   const DeskScope key=(Sector.gym,null,'2026-12-08');
   final sub=container.listen(filteredRecords(key),(a,b){});
   expect(sub.read(),hasLength(500));
   final search=container.read(deskFilter(key).notifier);
   for(final value in ['#105','muhammad shafeeq','000-555-0105']){
     search.replace(value);
     expect(sub.read().single['id'],105);
   }
   expect(gym.queries,1);
   container.invalidate(deskRecords(key));
   expect(sub.read().single['id'],105);
   expect(gym.queries,2);
   sub.close();
 });
 test('Write examples are not mistaken for offline reports',(){
   for(final command in ['Change member 105’s trainer to Maya','Restock Rice by 12 units','ട്രെയിനറെ മാറ്റൂ']){
     expect(isWriteCommand(command),isTrue);
   }
   expect(isWriteCommand('Who checked in today?'),isFalse);
 });
}
