part of 'gym_app.dart';

extension _TrainingPages on _MemberView {
  List<Widget> training() {
    final exercises = m.items('exercises');
    if (page == 'Workout') {
      final week = m.catalog['week'] as List;
      return [
        h(tr('My Plan', 'എന്റെ പ്ലാൻ')),
        heroPanel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Weekly programme', style: detail(12, white)),
              Text(
                'Strength & conditioning',
                style: editorial(23, color: white),
              ),
              gap(7),
              Text(
                '${m.records('sets').where((s) => s['day'] == today).length} sets logged today',
                style: detail(13, white),
              ),
            ],
          ),
          dark: true,
        ),
        btn('Create custom workout', () async {
          final f = await form('Create workout', ['Name', 'Exercise']);
          if (f != null && f.values.every((v) => v.isNotEmpty))
            await act('customWorkout', {
              'name': f['Name'],
              'exercise': f['Exercise'],
            });
        }),
        for (final w in (d['customWorkouts'] as List? ?? []))
          surfaceCard(
            actionRow(
              w['name'],
              () => open('session', {
                'name': exercises.any((e) => e['name'] == w['exercise'])
                    ? w['exercise']
                    : exercises.first['name'],
              }),
              sub: w['exercise'],
            ),
          ),
        eyebrow('This week'),
        for (int i = 0; i < 7; i++)
          surfaceCard(
            actionRow(
              '${['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i]} · ${week[i]}',
              () => open('session', {
                'name': i == 2
                    ? 'Barbell Back Squat'
                    : i == 1
                    ? 'Lat Pulldown'
                    : 'Bench Press',
              }),
              iconData: Icons.play_circle_outline,
              sub: i < 5 ? 'Strength session' : 'Recovery session',
            ),
          ),
        group([
          row('Exercise library', 'library'),
          row('Diet & nutrition', 'nutrition'),
        ]),
      ];
    }
    if (page == 'session') {
      final name = useState(
            args['name'] as String? ?? exercises.first['name'] as String,
          ),
          kg = useTextEditingController(text: '0'),
          reps = useTextEditingController(text: '10');
      final remaining = useState(0),
          deadline = useRef<DateTime?>(null),
          elapsed = useState(0),
          start = useMemoized(DateTime.now);
      useEffect(() {
        final t = Timer.periodic(const Duration(seconds: 1), (_) {
          final now = DateTime.now();
          elapsed.value = now.difference(start).inSeconds;
          remaining.value = math.max(
            0,
            deadline.value?.difference(now).inSeconds ?? 0,
          );
        });
        return t.cancel;
      }, []);
      final sets = m
          .records('sets')
          .where((s) => s['day'] == today && s['name'] == name.value)
          .toList();
      return [
        heroPanel(
          Center(child: Icon(Icons.fitness_center, color: gold, size: 60)),
          height: 105,
        ),
        note(
          'Session ${elapsed.value ~/ 60}:${(elapsed.value % 60).toString().padLeft(2, '0')}',
        ),
        h(name.value),
        DropdownButtonFormField<String>(
          value: name.value,
          items: [
            for (final e in exercises)
              DropdownMenuItem(
                value: e['name'] as String,
                child: Text(e['name']),
              ),
          ],
          onChanged: (v) => name.value = v!,
          decoration: const InputDecoration(labelText: 'Exercise'),
        ),
        if (sets.isNotEmpty)
          surfaceCard(
            Column(
              children: [
                for (final (i, s) in sets.indexed)
                  ListTile(
                    title: Text('Set ${i + 1}'),
                    trailing: Text("${s['kg']} kg   ×   ${s['reps']}"),
                  ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: kg,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Load (kg)'),
              ),
            ),
            wide(),
            Expanded(
              child: TextField(
                controller: reps,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Reps'),
              ),
            ),
          ],
        ),
        surfaceCard(
          Column(
            children: [
              note('Rest timer'),
              Text(
                '${remaining.value ~/ 60}:${(remaining.value % 60).toString().padLeft(2, '0')}',
                style: editorial(31, color: gold),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => deadline.value = DateTime.now().add(
                      Duration(seconds: remaining.value + 15),
                    ),
                    child: const Text('+15s'),
                  ),
                  TextButton(
                    onPressed: () {
                      deadline.value = null;
                      remaining.value = 0;
                    },
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ],
          ),
        ),
        btn('Complete set', () async {
          final load = double.tryParse(kg.text),
              count = int.tryParse(reps.text);
          ensure(
            load != null &&
                load >= 0 &&
                load <= 700 &&
                count != null &&
                count > 0 &&
                count <= 500,
            'Enter a valid load and rep count.',
          );
          await act('set', {'name': name.value, 'kg': load, 'reps': count});
          if (ctx.mounted) {
            deadline.value = DateTime.now().add(const Duration(seconds: 75));
            remaining.value = 75;
          }
        }),
      ];
    }
    if (page == 'library') {
      final search = useState(''),
          group = useState('All'),
          sel = useState<MemberJson?>(null);
      final filtered = exercises
          .where(
            (e) =>
                (group.value == 'All' || e['group'] == group.value) &&
                e['name'].toString().toLowerCase().contains(search.value),
          )
          .toList();
      return [
        h('Exercise Library'),
        TextField(
          onChanged: (s) => search.value = s.toLowerCase(),
          decoration: const InputDecoration(
            hintText: 'Search exercises',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        pillChoices(
          ['All', 'Chest', 'Back', 'Legs', 'Arms', 'Core'],
          group.value,
          (v) => group.value = v,
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 148,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (_, i) {
            final e = filtered[i];
            return InkWell(
              onTap: () => sel.value = e,
              child: surfaceCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heroPanel(
                      Icon(Icons.fitness_center, color: gold),
                      height: 57,
                    ),
                    gap(8),
                    Text(
                      e['name'],
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    note(e['equipment']),
                  ],
                ),
                padding: const EdgeInsets.all(10),
              ),
            );
          },
        ),
        if (sel.value != null) ...[
          eyebrow('How to · ${sel.value!['name']}'),
          surfaceCard(Text(sel.value!['cue'])),
          btn(
            'Start exercise',
            () => open('session', {'name': sel.value!['name']}),
          ),
        ],
      ];
    }
    if (page == 'nutrition') {
      final water = (d['water'][today] ?? 0) as int;
      return [
        h('Nutrition'),
        surfaceCard(
          Row(
            children: [
              SizedBox.square(
                dimension: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: (kcal / 2000).clamp(0, 1).toDouble(),
                        color: gold,
                        backgroundColor: sand,
                        strokeWidth: 7,
                      ),
                    ),
                    Text('$kcal\nkcal', textAlign: TextAlign.center),
                  ],
                ),
              ),
              wide(18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily energy'),
                    note('$kcal of 2,000 kcal logged'),
                    gap(8),
                    LinearProgressIndicator(
                      value: (kcal / 2000).clamp(0, 1).toDouble(),
                      color: gold,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        surfaceCard(
          actionRow(
            '💧 Water · ${(water / 1000).toStringAsFixed(2)} / 3 L',
            () => memberTry(ctx, () => act('water')),
            end: '+ 250 ml',
          ),
        ),
        pairCards([
          for (final key in ['protein', 'carbs', 'fat'])
            (
              key,
              '${m.records('meals').where((v) => v['day'] == today).fold<int>(0, (s, v) => s + ((v[key] as num?)?.round() ?? 0))} g',
            ),
        ]),
        eyebrow("Today's meals"),
        for (final meal in m.items('meals'))
          surfaceCard(
            actionRow(
              meal['name'],
              () => memberTry(ctx, () => act('meal', {'name': meal['name']})),
              sub: '${meal['food']} · ${meal['kcal']} kcal',
              end:
                  m
                      .records('meals')
                      .any(
                        (x) => x['name'] == meal['name'] && x['day'] == today,
                      )
                  ? 'Logged'
                  : '+ Log',
            ),
          ),
      ];
    }
    if (page == 'measurements') {
      final list = m.records('metrics'), photos = m.records('photos');
      return [
        h('Body Measurements'),
        if (photos.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in photos)
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        base64Decode(p['data']),
                        height: 135,
                        width: 105,
                        fit: BoxFit.cover,
                      ),
                    ),
                    note(p['day']),
                  ],
                ),
            ],
          ),
        btn('Add progress photo', () async {
          final f = await FilePicker.platform.pickFiles(
            type: FileType.image,
            withData: true,
          );
          if (f == null) return;
          final bytes = f.files.single.bytes;
          ensure(
            bytes != null && bytes.length <= 300000,
            'Choose an image under 300 KB.',
          );
          final codec = await ui.instantiateImageCodec(
            bytes!,
            targetWidth: 480,
          );
          final frame = await codec.getNextFrame();
          frame.image.dispose();
          codec.dispose();
          await act('photo', {'data': base64Encode(bytes)});
        }),
        if (list.isNotEmpty)
          surfaceCard(
            Column(
              children: [
                for (final k in [
                  'weight',
                  'bodyFat',
                  'chest',
                  'waist',
                  'hips',
                  'arms',
                  'thighs',
                  'neck',
                ])
                  if (list.last[k] != null)
                    ListTile(
                      title: Text(k),
                      trailing: Text(
                        "${list.last[k]} ${k == 'weight'
                            ? 'kg'
                            : k == 'bodyFat'
                            ? '%'
                            : 'cm'}",
                      ),
                    ),
              ],
            ),
          ),
        btn('Log new measurements', () async {
          final f = await form('Body measurements', [
            'Weight (kg)',
            'Waist (cm)',
            'Chest (cm)',
            'Body fat (%)',
            'Hips (cm)',
            'Arms (cm)',
            'Thighs (cm)',
            'Neck (cm)',
          ]);
          if (f == null) return;
          final args = <String, dynamic>{};
          final keys = [
            'weight',
            'waist',
            'chest',
            'bodyFat',
            'hips',
            'arms',
            'thighs',
            'neck',
          ];
          for (final (i, v) in f.values.indexed) {
            if (v.isEmpty && i > 0) continue;
            final n = double.tryParse(v);
            ensure(
              n != null &&
                  n.isFinite &&
                  n >= (i == 0 ? 10 : 1) &&
                  n <= (i == 0 ? 500 : 350),
              'Check the measurements.',
            );
            args[keys[i]] = n;
          }
          await act('measure', args);
        }),
      ];
    }
    final period = useState('1M'),
        range = {'1W': 7, '1M': 30, '3M': 90, '1Y': 365}[period.value]!,
        from = valueDay(-range);
    final records = m
            .records('metrics')
            .where((v) => v['day'].toString().compareTo(from) >= 0)
            .toList(),
        imperial = d['settings']?['units'] == 'Imperial';
    final pts = [
          for (final e in records)
            (e['weight'] as num).toDouble() * (imperial ? 2.20462 : 1),
        ],
        best = <String, num>{};
    for (final s in m.records('sets')) {
      best[s['name']] = math.max(best[s['name']] ?? 0, s['kg'] as num);
    }
    return [
      h(tr('Progress', 'പുരോഗതി')),
      pillChoices(
        ['1W', '1M', '3M', '1Y'],
        period.value,
        (v) => period.value = v,
      ),
      surfaceCard(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            note('Body weight'),
            Text(
              '${(weight * (imperial ? 2.20462 : 1)).toStringAsFixed(1)} ${imperial ? 'lb' : 'kg'}',
              style: editorial(27, color: dark ? white : charcoal),
            ),
            gap(),
            if (pts.length > 1)
              SizedBox(
                height: 110,
                width: double.infinity,
                child: CustomPaint(painter: _Trend(pts)),
              )
            else
              note('Log two measurements to see your trend.'),
            gap(),
            note('$from   —   $today'),
          ],
        ),
      ),
      pairCards([
        ('Body fat', '${records.lastOrNull?['bodyFat'] ?? '—'}%'),
        ('Logged sets', '${m.records('sets').length}'),
      ]),
      eyebrow('Personal records'),
      if (best.isEmpty) note('Complete a set to record your first lift.'),
      for (final entry in best.entries)
        surfaceCard(Text('${entry.key}  ·  ${entry.value} kg')),
      group([
        row('Body measurements & photos', 'measurements'),
        row('Nutrition & water', 'nutrition'),
        row('Attendance history', 'attendance'),
      ]),
    ];
  }
}
