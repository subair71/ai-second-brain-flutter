import 'package:sqlite3/sqlite3.dart';
import '../domain/gym.dart';

Database seedGym(DateTime day, {GymBranch branch = GymBranch.dubaiMarina}) {
  final db = sqlite3.openInMemory();
  try {
    for (final _ in seedGymSteps(db, day, branch: branch)) {}
    return db;
  } catch (_) {
    db.dispose();
    rethrow;
  }
}

Iterable<int> seedGymSteps(
  Database db,
  DateTime day, {
  GymBranch branch = GymBranch.dubaiMarina,
}) sync* {
  final today = dateOnly(day);
  final first = historyStart(today, months: gymHistoryMonths);
  db.execute('''
      BEGIN;
      CREATE TABLE days(dt TEXT PRIMARY KEY,n INTEGER);
      CREATE TABLE members(id INTEGER PRIMARY KEY,name TEXT,phone TEXT,trainer TEXT,plan TEXT,joined TEXT,expires TEXT,price INTEGER);
      CREATE TABLE visits(id INTEGER,dt TEXT,arrived TEXT,departed TEXT,method TEXT);
      CREATE TABLE pt_sessions(member_id INTEGER,dt TEXT,trainer TEXT,slot TEXT,status TEXT);
      CREATE TABLE bills(id INTEGER,dt TEXT,amount INTEGER,paid INTEGER,kind TEXT);
      CREATE TABLE costs(dt TEXT,category TEXT,amount INTEGER);
      CREATE TABLE events(dt TEXT,kind TEXT,label TEXT,details TEXT);
      CREATE INDEX perMember ON visits(id,dt);
      CREATE INDEX visitDate ON visits(dt);
      CREATE INDEX ptDate ON pt_sessions(dt,member_id);
      CREATE INDEX billDate ON bills(dt,id);
      CREATE INDEX billMember ON bills(id);
    ''');
  yield* _seedMembers(db, today, branch);
  yield* _insertHistory(db, today, first, today, branch);
  _seedRegisters(db, today, first, today);
  yield 0;
  db.execute('''
      COMMIT;
      PRAGMA query_only=ON;
    ''');
}

Iterable<int> _seedMembers(Database db, DateTime day, GymBranch branch) sync* {
  const first = [
    'Asha',
    'Ravi',
    'Neha',
    'Adil',
    'Sara',
    'Nikhil',
    'Hiba',
    'Vivek',
    'Diya',
    'Bilal',
    'Meera',
    'Maya',
    'Deepak',
    'Sameer',
    'Lina',
    'Zain',
    'Noor',
    'Fathima',
    'Anoop',
    'Sana',
    'Riya',
    'Ajay',
    'John',
    'Leena',
    'Zoya',
  ];
  const last = [
    'Nair',
    'Kumar',
    'Roy',
    'Ali',
    'James',
    'Das',
    'Noor',
    'Raj',
    'Jose',
    'Dev',
    'Mathew',
    'Paul',
    'Shah',
    'Varma',
    'Thomas',
    'Menon',
    'Khan',
    'Rao',
    'George',
    'Joseph',
  ];
  const coaches = [
    'Maya',
    'Arjun',
    'Zara',
    'Naveen',
    'Faisal',
    'Reena',
    'Akhil',
    'Mary',
    'Aman',
    'Roshni',
  ];
  final add = db.prepare('INSERT INTO members VALUES(?,?,?,?,?,?,?,?)');
  final offset = branch.index * 17;
  try {
    for (var i = 1; i <= 500; i++) {
      final name = i == 105 && branch == GymBranch.dubaiMarina
          ? 'Muhammad Shafeeq'
          : '${first[(i - 1 + offset) % first.length]} ${last[((i - 1) ~/ first.length + offset) % last.length]}';
      final age = i <= 180
          ? 740 + i
          : i <= 300
          ? 400 + i
          : (i * 37 + offset) % 365;
      final joined = day.subtract(Duration(days: age));
      final expired =
          (i + offset) % 11 == 0 &&
          joined.isBefore(day.subtract(const Duration(days: 40)));
      final expiry = expired
          ? day.subtract(Duration(days: 1 + i % 29))
          : day.add(Duration(days: 1 + (i * 13 + offset) % 31));
      final premium = (i + offset) % 4 == 0;
      add.execute([
        i,
        name,
        '000-${555 + branch.index}-${i.toString().padLeft(4, "0")}',
        coaches[(i * 7 + i ~/ 13 + offset) % coaches.length],
        premium ? 'Plus' : 'Basic',
        dayKey(joined),
        dayKey(expiry),
        premium ? 240 : 150,
      ]);
      if (i % 50 == 0) yield i;
    }
  } finally {
    add.dispose();
  }
}

// Extend the original default-branch file in place. Existing bills, visits,
// members and desk edits keep their original IDs and values.
void extendGymHistory(Database db, {GymBranch branch = GymBranch.dubaiMarina}) {
  final bounds = db
      .select('SELECT min(dt) AS first, max(dt) AS last FROM days')
      .single;
  final today = DateTime.parse('${bounds["last"]}T00:00:00Z');
  final first = DateTime.parse('${bounds["first"]}T00:00:00Z');
  final start = historyStart(today, months: gymHistoryMonths);
  if (!first.isAfter(start)) return;
  db.execute('PRAGMA query_only=OFF; BEGIN IMMEDIATE;');
  try {
    final end = first.subtract(const Duration(days: 1));
    for (final _ in _insertHistory(db, today, start, end, branch)) {}
    _seedRegisters(db, today, start, end);
    db.execute('CREATE INDEX IF NOT EXISTS billMember ON bills(id); COMMIT;');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  } finally {
    db.execute('PRAGMA query_only=ON');
  }
}

Iterable<int> _insertHistory(
  Database db,
  DateTime today,
  DateTime first,
  DateTime last,
  GymBranch branch,
) sync* {
  final start = dayKey(first), end = dayKey(last);
  db.execute(
    '''
    WITH RECURSIVE span(dt,n) AS (
      SELECT ?,? UNION ALL SELECT date(dt,'-1 day'),n+1 FROM span WHERE dt>?
    ) INSERT INTO days SELECT dt,n FROM span
  ''',
    [end, today.difference(last).inDays, start],
  );
  // A bounded view lets the same seed queries fill a new database or only the
  // missing historical dates in an existing file.
  final offset = branch.index * 17;
  for (
    var chunk = last;
    !chunk.isBefore(first);
    chunk = chunk.subtract(const Duration(days: 14))
  ) {
    final lower = chunk.subtract(const Duration(days: 13));
    final lo = lower.isBefore(first) ? first : lower;
    db.execute(
      "CREATE TEMP VIEW seed_days AS SELECT * FROM days WHERE dt BETWEEN '${dayKey(lo)}' AND '${dayKey(chunk)}'",
    );
    yield today.difference(chunk).inDays;
    db.execute('''
    INSERT INTO visits
    WITH slots AS (
      SELECT id,dt,n,CASE WHEN id=105 THEN 390 WHEN n=0 AND (id+$offset)%9=0 THEN 1180+id%40
      ELSE 330+((id*71+n*41+$offset)%780) END AS mins
      FROM members CROSS JOIN seed_days
      WHERE dt BETWEEN joined AND expires AND NOT(id%17=0 AND n<21)
      AND ((id*17+n*31+id*n*7+(id*id)%83+$offset)%101<39 OR (id=105 AND n%3=0) OR (id=1+n%7)))
    SELECT id,dt,printf('%02d:%02d',mins/60,mins%60),
      CASE WHEN n=0 AND mins+55+id%35>1230 THEN NULL ELSE printf('%02d:%02d',(mins+55+id%35)/60,(mins+55+id%35)%60) END,
      CASE WHEN id%3=0 THEN 'Biometric' WHEN id%3=1 THEN 'QR' ELSE 'Desk' END FROM slots;
    INSERT INTO pt_sessions
    SELECT m.id,d.dt,m.trainer,printf('%02d:%02d',7+(m.id+d.n)%12,(m.id%2)*30),
      CASE WHEN d.n=0 AND (m.id+d.n)%3=0 THEN 'Scheduled' ELSE 'Completed' END
      FROM members m JOIN seed_days d ON d.dt BETWEEN m.joined AND m.expires
      WHERE m.id%5=0 AND (d.n=0 OR (m.id+d.n)%14=0);
    INSERT INTO bills
    SELECT id,dt,price,CASE WHEN id%8=0 AND n<30 THEN 0 ELSE price END,
      CASE WHEN dt=joined THEN 'New' ELSE 'Renewal' END
      FROM members CROSS JOIN seed_days WHERE dt>=joined AND dt<=expires AND (dt=joined OR
      (dt>joined AND substr(dt,9,2)=printf('%02d',1+(id%27)) AND substr(dt,1,7)<>substr(joined,1,7)));
    DROP VIEW seed_days;
  ''');
  }
}

// Old browser operation logs address an edited event or expense by row ID.
// Keep the original recent-year IDs and use negative IDs for the older year,
// leaving newly added records in the same positive sequence as before.
void _seedRegisters(
  Database db,
  DateTime today,
  DateTime first,
  DateTime last,
) {
  final oneYear = dayKey(historyStart(today));
  final start = dayKey(first), end = dayKey(last);
  const expenses = """
    SELECT dt,'Salary' AS category,15800+n*2 AS amount,1 AS kind,n FROM days WHERE substr(dt,9)='01'
      UNION ALL SELECT dt,'Rent',4800,2,n FROM days WHERE substr(dt,9)='02'
      UNION ALL SELECT dt,'Electricity',960+n,3,n FROM days WHERE substr(dt,9)='05'
      UNION ALL SELECT dt,'Supplies',50+n%60,4,n FROM days WHERE n%5=0
  """;
  const events = """
    SELECT dt,'classes' AS kind,'Yoga' AS label,'07:00' AS details,1 AS sequence,n FROM days
      UNION ALL SELECT dt,'classes','Strength','17:30',2,n FROM days
      UNION ALL SELECT dt,'trials','Trial '||n,'10:30',3,n FROM days WHERE n%2=0
      UNION ALL SELECT dt,'leads','Enquiry '||n,CASE WHEN n%2=0 THEN 'Trial' ELSE 'Follow up' END,4,n FROM days
      UNION ALL SELECT dt,'leads','Referral '||n,'Call back',5,n FROM days WHERE n%3=0
  """;
  for (final recent in [true, false]) {
    final span = recent ? 'dt>=?' : 'dt<?';
    final sign = recent ? '' : '-';
    db.execute(
      '''
      INSERT INTO costs(rowid,dt,category,amount)
      SELECT ${sign}row_number() OVER (ORDER BY kind,CASE WHEN kind=2 THEN -n ELSE n END),dt,category,amount
      FROM ($expenses) WHERE $span AND dt BETWEEN ? AND ?
    ''',
      [oneYear, start, end],
    );
    db.execute(
      '''
      INSERT INTO events(rowid,dt,kind,label,details)
      SELECT ${sign}row_number() OVER (ORDER BY sequence,CASE WHEN sequence<=2 THEN -n ELSE n END),dt,kind,label,details
      FROM ($events) WHERE $span AND dt BETWEEN ? AND ?
    ''',
      [oneYear, start, end],
    );
  }
}
