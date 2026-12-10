import 'club.dart';

class GymBrand {
  final String id, name;
  final List<String> locations;
  final int color;
  GymBrand(this.id, this.name, this.locations, this.color) {
    ensure(id.isNotEmpty && id!='demo', 'Invalid gym ID.');
    ensure(name.trim().isNotEmpty && name.length<=64, 'Enter a gym name (up to 64 characters).');
    ensure(locations.isNotEmpty && locations.length<=3 &&
        locations.every((s)=>s.trim().isNotEmpty && s.length<=40) &&
        locations.map((s)=>s.toLowerCase()).toSet().length==locations.length,
        'Enter one to three different branch names.');
  }
  factory GymBrand.fromJson(RowData json)=>GymBrand(json['id'],json['name'],
      List<String>.from(json['branches']),json['color'] as int);
  RowData toJson()=>{'id':id,'name':name,'branches':locations,'color':color};
  Club empty(DateTime at)=>Club.empty(at,gymName:name,tenantId:id,
      branches:['All branches',...locations],brandColor:color);
}

// Each command is replayed at its original business date, including after restart.
Club restoreGym(GymBrand brand,List<dynamic> events,DateTime now) {
  var gym=brand.empty(events.isEmpty?now:DateTime.parse(events.first['at']));
  for(final event in events){
    final at=DateTime.parse(event['at']);
    if(clubDate(at)!=gym.dt)gym=Club.copy(gym,at);
    gym.apply(Map<String,dynamic>.from(event['command']),'Owner');
  }
  return Club.copy(gym,now);
}
