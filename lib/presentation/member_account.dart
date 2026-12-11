part of 'gym_app.dart';

extension _AccountPages on _MemberView {
  List<Widget> account() {
    if (page == 'goals') {
      final goal = useState('${d['goal']}'),
          name = useTextEditingController(text: d['name']),
          height = useTextEditingController(text: '${d['height'] ?? ''}'),
          mass = useTextEditingController(
            text: weight == 0 ? '' : weight.toString(),
          );
      return [
        const LinearProgressIndicator(value: .65, color: gold),
        h("What's your goal?"),
        for (final pair in [
          ('Lose weight', 'Burn fat and get lean'),
          ('Build muscle', 'Gain strength and size'),
          ('Improve stamina', 'Cardio and endurance'),
          ('Stay fit', 'Balance and flexibility'),
        ])
          surfaceCard(
            RadioListTile<String>(
              value: pair.$1,
              groupValue: goal.value,
              onChanged: (v) => goal.value = v!,
              title: Text(pair.$1),
              subtitle: Text(pair.$2),
            ),
            padding: EdgeInsets.zero,
            border: goal.value == pair.$1 ? gold : null,
          ),
        eyebrow('Your details'),
        for (final pair in [
          ('Name', name),
          ('Height (cm)', height),
          ('Weight (kg)', mass),
        ])
          TextField(
            controller: pair.$2,
            keyboardType: pair.$1 == 'Name'
                ? TextInputType.name
                : const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: pair.$1),
          ),
        btn('Continue', () async {
          final n = name.text.trim(),
              ht = double.tryParse(height.text),
              wt = double.tryParse(mass.text);
          ensure(
            n.isNotEmpty &&
                n.length <= 60 &&
                ht != null &&
                ht >= 50 &&
                ht <= 260 &&
                wt != null &&
                wt >= 10 &&
                wt <= 500,
            'Enter your name, height and weight.',
          );
          await act('profile', {
            'name': n,
            'height': ht,
            'weight': wt,
            'goal': goal.value,
            'profileSet': true,
          });
          if (!ctx.mounted) return;
          if (advance != null) {
            await advance!();
          } else {
            Navigator.pop(ctx);
          }
        }),
      ];
    }
    if (page == 'Home') {
      final frozen = d['frozen'] == true || d['frozen'] is String;
      final active = d['expires'].toString().compareTo(today) >= 0 && !frozen;
      final days =
          DateTime.tryParse(d['expires'] ?? '')
              ?.difference(DateTime.parse(today))
              .inDays ??
          0;
      final booked =
          (d['bookings'] as Map).entries
              .where(
                (e) =>
                    e.key.toString().split('|').length == 4 &&
                    e.key.toString().split('|')[2].compareTo(today) >= 0,
              )
              .toList()
            ..sort(
              (a, b) => a.key
                  .toString()
                  .split('|')[2]
                  .compareTo(b.key.toString().split('|')[2]),
            );
      final slot = booked.firstOrNull?.key.toString().split('|');
      final session = slot == null
          ? null
          : m.items('classes').where((v) => v['id'] == slot[1]).firstOrNull;
      return [
        heroPanel(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Membership · ${d['plan'] == '' ? 'No plan' : d['plan']}',
                      style: detail(12, white),
                    ),
                    Text(
                      active
                          ? '$days days left'
                          : frozen
                          ? 'Membership frozen'
                          : 'Choose a plan',
                      style: editorial(22, color: white),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => open(active ? 'pass' : 'plans'),
                style: FilledButton.styleFrom(
                  backgroundColor: ivory,
                  foregroundColor: wine,
                ),
                child: Text(active ? 'Check-in' : 'Plans'),
              ),
            ],
          ),
          dark: true,
        ),
        pairCards([
          (tr('Calories', 'കലോറി'), '$kcal'),
          (
            tr('Steps', 'ചുവടുകൾ'),
            d['stepsDay'] == today ? '${d['steps']}' : '0',
          ),
        ]),
        surfaceCard(
          Row(
            children: [
              const Icon(Icons.groups_2_outlined, color: gold),
              wide(12),
              Expanded(
                child: Text(
                  'Gym crowd now\n${m.crowd} people',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.bar_chart, color: gold),
            ],
          ),
        ),
        eyebrow(tr("Today's workout", 'ഇന്നത്തെ വർക്കൗട്ട്')),
        InkWell(
          onTap: () => open('Workout'),
          child: heroPanel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                note('Weekly strength plan'),
                Text(
                  m.catalog['week'][DateTime.now().weekday - 1],
                  style: editorial(26),
                ),
                note('View exercises and start logging'),
              ],
            ),
          ),
        ),
        eyebrow(tr('Upcoming class', 'അടുത്ത ക്ലാസ്')),
        surfaceCard(
          actionRow(
            booked.isEmpty
                ? 'Find your next class'
                : session?['name'] ?? slot![1],
            () => open('Classes'),
            sub: booked.isEmpty
                ? 'See the schedule'
                : '${slot![2]} · ${slot[3]} · ${booked.first.value}',
          ),
        ),
        surfaceCard(
          actionRow(
            tr('Ask your gym assistant', 'വോയ്സ് അസിസ്റ്റന്റ്'),
            voice,
            iconData: Icons.graphic_eq,
            sub: 'English · മലയാളം',
          ),
        ),
        group([
          row('Nutrition', 'nutrition'),
          row('Challenges & leaderboard', 'challenges'),
          row('Gym store', 'store'),
        ]),
      ];
    }
    if (page == 'Profile')
      return [
        Center(
          child: CircleAvatar(
            radius: 37,
            backgroundColor: gold,
            child: Text(firstName[0], style: editorial(30)),
          ),
        ),
        Center(child: h(d['name'])),
        Center(child: note('Member #${d['id']}')),
        pairCards([
          ('Visits', '${m.records('attendance').length}'),
          ('Weight', '${weight} kg'),
          ('Points', '${d['points']}'),
        ]),
        InkWell(
          onTap: () => open('plans'),
          child: heroPanel(
            Text(
              '${d['plan'] == '' ? 'Membership' : d['plan']}  ·  ${d['expires'] == '' ? 'Choose a plan' : d['expires']}',
              style: editorial(20, color: white),
            ),
            dark: true,
          ),
        ),
        group([
          row('Personal details', 'goals', icon: Icons.person_outline),
          if (!m.sample && m.role == 'member')
            btn('Activate owner account', () async {
              final f = await form('Verify your gym owner key', ['Owner key'], secret:true);
              if (f != null && f['Owner key']!.isNotEmpty) await m.claimOwner(f['Owner key']!);
            }),
          row('Payments & invoices', 'payments', icon: Icons.receipt_long),
          row('Membership plans', 'plans'),
          row('Attendance history', 'attendance'),
          row('Trainer & personal training', 'trainer'),
          row('Refer & earn', 'rewards'),
          row('Gym store', 'store'),
          row('Settings', 'settings'),
          row('Connected devices', 'devices', icon: Icons.watch_outlined),
          row('Help & support', 'support'),
        ]),
        if (m.sample) note('Sample gym · changes stay on this device.'),
      ];
    if (page == 'devices') {
      return [
        h('Connected devices'),
        note(
          'Import today’s step total from Apple Health or Health Connect. Your watch must first sync to the health app.',
        ),
        pairCards([
          ('Today', '${d['stepsDay'] == today ? d['steps'] : 0} steps'),
        ]),
        btn('Import my steps', () async {
          ensure(!kIsWeb, 'Step import is available on Android and iPhone.');
          final approved = await showDialog<bool>(
            context: ctx,
            builder: (context) => AlertDialog(
              title: const Text('Import today’s steps?'),
              content: Text(
                m.sample
                    ? 'Only the daily total is saved in the sample on this device.'
                    : 'Your daily step total will be saved to your gym member profile.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Continue'),
                ),
              ],
            ),
          );
          if (approved != true) return;
          final health = fitness.Health();
          await health.configure();
          final authorized = await health.requestAuthorization(
            [fitness.HealthDataType.STEPS],
            permissions: [fitness.HealthDataAccess.READ],
          );
          ensure(
            authorized,
            'Allow access to steps in your device health settings.',
          );
          final now = DateTime.now();
          final start = DateTime.parse('${m.today}T00:00:00+05:30');
          final value = await health.getTotalStepsInInterval(start, now);
          ensure(
            value != null && value > 0,
            'No steps were available. Check your health app and permissions.',
          );
          await act('steps', {'value': value});
        }),
        btn('Log steps', () async {
          final f = await form('Steps today', ['Steps']);
          if (f != null) {
            final n = int.tryParse(f['Steps']!);
            ensure(
              n != null && n >= 0 && n <= 150000,
              'Enter a valid step count.',
            );
            await act('steps', {'value': n});
          }
        }),
      ];
    }
    if (page == 'notifications') {
      final ns = m.records('notifications');
      return [
        h('Notifications'),
        TextButton(
          onPressed: () => memberTry(ctx, () => act('read')),
          child: const Text('Mark all as read'),
        ),
        if (ns.isEmpty) note('No notifications yet.'),
        for (final n in ns)
          surfaceCard(
            ListTile(
              leading: Icon(
                n['read'] == true
                    ? Icons.notifications_none
                    : Icons.notifications_active,
                color: gold,
              ),
              title: Text(n['title']),
            ),
          ),
      ];
    }
    if (page == 'privacy') {
      return [
        h('Privacy & data'),
        note(
          m.sample
              ? 'The sample profile, workouts and photos stay on this device. Using voice sends audio and relevant sample records to Gemini.'
              : 'Your gym stores your profile, bookings, fitness records and payments. Owners can read member messages and handle support requests.',
        ),
        note(
          'Step import reads the current gym day’s total after you choose to import. You can revoke access in your device health settings.',
        ),
        note(
          'Voice sends each recording and a summary of your gym activity to Gemini to answer your question. Microphone access can be revoked in device settings.',
        ),
        if (!m.sample) row('Send a data request to the gym', 'support'),
      ];
    }
    if (page == 'settings') {
      final settings = d['settings'] as Map;
      return [
        h(tr('Settings', 'ക്രമീകരണങ്ങൾ')),
        eyebrow('Preferences'),
        if ((m.brand['branches'] as List? ?? []).isNotEmpty)
          surfaceCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Home gym branch'),
                gap(8),
                pillChoices(
                  List<String>.from(m.brand['branches']),
                  settings['branch'] ?? m.brand['branches'].first,
                  (value) =>
                      memberTry(ctx, () => act('branch', {'value': value})),
                ),
              ],
            ),
          ),
        surfaceCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Language'),
              pillChoices(
                ['English', 'മലയാളം'],
                settings['language'] ?? 'English',
                (v) => memberTry(
                  ctx,
                  () => act('settings', {'field': 'language', 'value': v}),
                ),
              ),
              gap(10),
              const Text('Measurement units'),
              pillChoices(
                ['Metric', 'Imperial'],
                settings['units'] ?? 'Metric',
                (v) => memberTry(
                  ctx,
                  () => act('settings', {'field': 'units', 'value': v}),
                ),
              ),
            ],
          ),
        ),
        for (final p in [
          ('dark', 'Dark mode'),
          ('classReminders', 'Class reminders'),
          ('workoutReminders', 'Workout reminders'),
          ('waterReminders', 'Water reminders'),
          ('offers', 'Offers & promotions'),
        ])
          surfaceCard(
            SwitchListTile(
              title: Text(p.$2),
              value: settings[p.$1] == true,
              onChanged: (v) => memberTry(ctx, () async {
                await reminderPreference(m, p.$1, v);
                await act('settings', {'field': p.$1, 'value': v});
              }),
            ),
            padding: EdgeInsets.zero,
          ),
        row('Connected devices', 'devices', icon: Icons.watch_outlined),
        row('Help & support', 'support'),
        row('Privacy & data', 'privacy'),
        if (!m.sample)
          btn('Change password', () async {
            final fields = await form('Change password', [
              'New password',
              'Confirm password',
            ], secret: true);
            if (fields == null) return;
            final password = fields['New password']!;
            ensure(
              password.length >= 8 && password == fields['Confirm password'],
              'Enter two matching passwords of at least eight characters.',
            );
            await sb.Supabase.instance.client.auth.updateUser(
              sb.UserAttributes(password: password),
            );
            if (ctx.mounted)
              ScaffoldMessenger.of(
                ctx,
              ).showSnackBar(const SnackBar(content: Text('Password updated')));
          }),
        btn(m.sample ? 'Leave sample gym' : 'Log out', () async {
          if (logout != null) {
            Navigator.of(ctx).popUntil((r) => r.isFirst);
            await logout!();
          }
        }),
      ];
    }
    if (page == 'rewards')
      return [
        h('Invite friends, get 15 days free.'),
        note(
          'A friend can apply your code before their first paid membership.',
        ),
        surfaceCard(
          actionRow(
            d['id'],
            () => Clipboard.setData(ClipboardData(text: d['id'])),
            end: 'Copy',
          ),
        ),
        btn(
          'Share via WhatsApp',
          () => launchUrl(
            Uri.https('wa.me', '', {
              'text':
                  'Join ${m.brand['name']} with my referral code ${d['id']}.',
            }),
            mode: LaunchMode.externalApplication,
          ),
        ),
        pairCards([
          ('Reward points', '${d['points']}'),
          ('Guest pass', d['guest']?['code'] ?? '—'),
        ]),
        if (!m.sample)
          btn('Apply a referral code', () async {
            final f = await form('Referral', ['Code']);
            if (f != null) await act('referral', {'code': f['Code']});
          }),
        btn('Generate guest pass', () => act('guest')),
      ];
    if (page == 'challenges')
      return [
        h('Challenges'),
        heroPanel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Monthly attendance challenge',
                style: editorial(23, color: white),
              ),
              Text('Earn 10 points for a gym visit.', style: detail(13, white)),
            ],
          ),
          dark: true,
        ),
        if (d['challenge'] != true)
          btn('Join challenge', () => act('challenge')),
        eyebrow('Leaderboard'),
        for (final (i, v) in m.leaderboard.indexed)
          surfaceCard(
            ListTile(
              leading: Text('${i + 1}'),
              title: Text(v['name']),
              trailing: Text('${v['points']}'),
            ),
          ),
        eyebrow('Your badges'),
        note(
          m.records('attendance').length >= 7
              ? '🏅 Seven visits'
              : 'Log seven visits to earn your first badge.',
        ),
      ];
    if (page == 'chat') {
      final input = useTextEditingController();
      return [
        h('Chat with trainer'),
        for (final msg in m.records('messages'))
          Align(
            alignment: msg['from'] == 'You'
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 310),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: msg['from'] == 'You' ? wine : sand,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                msg['text'],
                style: detail(15, msg['from'] == 'You' ? white : wine),
              ),
            ),
          ),
        TextField(
          controller: input,
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Type a message'),
        ),
        btn('Send message', () async {
          if (input.text.trim().isEmpty) return;
          await act('chat', {'text': input.text.trim()});
          input.clear();
        }),
        if (m.sample)
          note('Sample conversation. Messages stay on this device.'),
      ];
    }
    final contact = m.catalog['contact'] as Map? ?? {};
    final phone = (contact['phone'] ?? '').toString().replaceAll(
      RegExp(r'[^+0-9]'),
      '',
    );
    final whatsapp = (contact['whatsapp'] ?? '').toString().replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final address = (contact['address'] ?? '').toString();
    return [
      h('Help & Support'),
      if (phone.isNotEmpty)
        btn(
          'Call gym',
          () => launchUrl(
            Uri(scheme: 'tel', path: phone),
            mode: LaunchMode.externalApplication,
          ),
        ),
      if (whatsapp.isNotEmpty)
        btn(
          'WhatsApp the gym',
          () => launchUrl(
            Uri.https('wa.me', '/$whatsapp'),
            mode: LaunchMode.externalApplication,
          ),
        ),
      if (address.isNotEmpty)
        btn(
          'Directions',
          () => launchUrl(
            Uri.https('www.google.com', '/maps/search/', {
              'api': '1',
              'query': address,
            }),
            mode: LaunchMode.externalApplication,
          ),
        ),
      btn('Rate your last class', () async {
        final f = await form('Class feedback', ['Stars (1–5)', 'Comment']);
        if (f != null) {
          final n = int.tryParse(f['Stars (1–5)']!);
          ensure(n != null && n >= 1 && n <= 5, 'Choose 1–5 stars.');
          await act('rating', {'stars': n, 'comment': f['Comment']});
        }
      }),
      eyebrow('FAQs'),
      for (final qa in [
        (
          'How do I freeze my membership?',
          'Open Payments & invoices and choose Freeze membership.',
        ),
        (
          'Can I cancel a booked class?',
          'Open the class and cancel at least two hours before it starts.',
        ),
        (
          'How do I contact my trainer?',
          'Open a trainer profile and choose Chat.',
        ),
      ])
        surfaceCard(
          ExpansionTile(
            title: Text(qa.$1),
            children: [
              Padding(padding: const EdgeInsets.all(12), child: Text(qa.$2)),
            ],
          ),
        ),
      btn('Raise a ticket or send feedback', () async {
        final f = await form('Contact the gym', ['Message']);
        if (f != null && f['Message']!.isNotEmpty)
          await act('ticket', {'text': f['Message']});
      }),
      for (final t in m.records('tickets').reversed)
        surfaceCard(Text(t['text'])),
    ];
  }
}
