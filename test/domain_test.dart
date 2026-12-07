import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/domain/use_cases.dart';

class FakeAI implements Intelligence {
  Json? last;
  @override Future<Json> request(Json payload)async{
    last=payload;
    return {'answer':'Invoice at 11 AM','sources':['m','unknown','m']};
  }
}
void main(){
  final day=DateTime(2026,12,7,11);
  final m=Memory(id:'m',title:'Invoice',body:'Send invoice to Derick at 11 AM.',created:day);
  final r=Reminder(id:'r',title:'Send invoice',due:day,note:m.id,repeat:'Weekly');
  const edit=EditWorkspace();
  final w=edit.save(const Workspace(),m,r);
  test('No duplicates after editing',(){
    final next=edit.save(w,m,r);
    expect(next.notes.length,1);expect(next.tasks.length,1);
  });
  test('Local round trip keeps links',(){
    final decoded=Workspace.from(jsonDecode(jsonEncode(w.json)));
    expect(decoded.linked('m')?.id,'r');
    expect(decoded.note('m')?.body,m.body);
  });
  test('Complete weekly task and remove linked data',(){
    final after=edit.toggle(w,'r');
    expect(after.upcoming.single.due,DateTime(2026,12,14,11));
    expect(after.task('r')?.done,isTrue);
    expect(edit.remove(after,'m').tasks,isEmpty);
  });
  test('Month end and weekday repeat',(){
    expect(r.copy(due:DateTime(2028,1,31,14),repeat:'Monthly').next,DateTime(2028,2,29,14));
    expect(r.copy(due:DateTime(2026,12,11,10),repeat:'Weekdays').next,DateTime(2026,12,14,10));
  });
  test('Only valid source IDs returned',()async{
    final api=FakeAI();final answer=await AskMemories(api)(w,'What time?',only:'m');
    expect(answer.sources,['m']);expect((api.last!['notes'] as List).length,1);
  });
  test('Opt-out prevents API call',()async{
    final api=FakeAI();
    await expectLater(AskMemories(api)(w.copy(settings:{'chat':false}),'Q'),throwsException);
    expect(api.last,isNull);
  });
}
