part of 'gym_app.dart';

extension _ClubPages on _MemberView {
  List<Widget> club() {
    final classes = m.items('classes');
    if (page == 'pass') {
      final code = useState(''), error = useState(''), seconds = useState(0);
      useEffect(() {
        var valid = true, working = false;
        Future<void> renew() async {
          if (working) return;
          working = true;
          try {
            final value = await m.pass();
            if (valid) {
              code.value = value;
              seconds.value = 30;
              error.value = '';
            }
          } catch (e) {
            if (valid) {
              code.value = '';
              error.value = cleanError(e);
            }
          } finally {
            working = false;
          }
        }

        renew();
        final t = Timer.periodic(const Duration(seconds: 1), (_) {
          if (seconds.value > 1) {
            seconds.value--;
          } else {
            if (code.value.isNotEmpty) code.value = '';
            if (error.value.isEmpty) renew();
          }
        });
        return () {
          valid = false;
          t.cancel();
        };
      }, []);
      return [
        h('Check-in'),
        Center(child: note('Show this code at the gym entrance')),
        surfaceCard(
          Column(
            children: [
              if (code.value.isNotEmpty)
                QrImageView(data: code.value, size: 210, backgroundColor: white)
              else if (error.value.isNotEmpty)
                Text(error.value)
              else
                const CircularProgressIndicator(),
              gap(),
              Text('${d['name']} · #${d['id']}'),
              note('Refreshes in ${seconds.value}s'),
            ],
          ),
        ),
        row('Attendance history', 'attendance'),
        if (m.sample)
          btn('Simulate sample check-in', () async {
            await act('sampleCheckin');
            if (ctx.mounted) say('Sample visit recorded');
          }),
      ];
    }
    if (page == 'attendance') {
      final month = useState(0);
      final now = DateTime.parse(today),
          first = DateTime(now.year, now.month + month.value),
          n = DateTime(first.year, first.month + 1, 0).day;
      final visit = m.records('attendance'),
          dates = visit.map((e) => e['day']).toSet();
      int best = 0, streak = 0;
      DateTime? prior;
      for (final date in dates.whereType<String>().toList()..sort()) {
        final dt = DateTime.parse(date);
        streak = prior != null && dt.difference(prior).inDays == 1
            ? streak + 1
            : 1;
        prior = dt;
        best = math.max(best, streak);
      }
      return [
        h('Attendance'),
        surfaceCard(
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => month.value--,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(DateFormat('MMMM yyyy').format(first)),
                  IconButton(
                    onPressed: month.value < 0 ? () => month.value++ : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 7,
                children: [
                  for (final c in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                    Center(child: Text(c)),
                  for (int i = 1; i < first.weekday; i++) const SizedBox(),
                  for (int i = 1; i <= n; i++)
                    Builder(
                      builder: (_) {
                        final active = dates.contains(
                          DateFormat('yyyy-MM-dd')
                              .format(DateTime(first.year, first.month, i)),
                        );
                        return Container(
                          margin: const EdgeInsets.all(2),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active ? charcoal : null,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$i',
                            style: TextStyle(color: active ? white : null),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        pairCards([
          (
            'Visits this month',
            '${visit.where((v) => v['day'].toString().startsWith(DateFormat('yyyy-MM').format(first))).length}',
          ),
          ('Longest streak', '$best days'),
        ]),
        eyebrow('Recent visits'),
        for (final v in visit.reversed.take(30))
          surfaceCard(
            Text(
              '${v['day']}  ·  ${DateFormat('jm').format(DateTime.parse(v['at']).toLocal())}',
            ),
          ),
      ];
    }
    if (page == 'plans') {
      final period = useState('Quarterly'),
          selected = useState(
            m.items('plans').any((p) => p['name'] == 'Gold')
                ? 'Gold'
                : m.items('plans').firstOrNull?['name'] as String? ?? '',
          );
      final months = {
        'Monthly': 1,
        'Quarterly': 3,
        'Yearly': 12,
      }[period.value]!;
      return [
        h('Choose your plan'),
        pillChoices(
          ['Monthly', 'Quarterly', 'Yearly'],
          period.value,
          (v) => period.value = v,
        ),
        for (final p in m.items('plans'))
          InkWell(
            onTap: () => selected.value = p['name'],
            child: surfaceCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['name'],
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  gap(10),
                  Text(
                    '₹${(p['price'] * months / 3).round()} / $months months',
                    style: editorial(24, color: dark ? white : charcoal),
                  ),
                  gap(8),
                  note(p['perks']),
                ],
              ),
              border: selected.value == p['name'] ? gold : null,
            ),
          ),
        if (selected.value.isEmpty)
          note('The gym has not published membership plans yet.')
        else
          btn(
            'Continue with ${selected.value}',
            () => open('checkout', {
              'kind': 'plan',
              'item': selected.value,
              'months': months,
              'base':
                  (m
                              .items('plans')
                              .firstWhere(
                                (p) => p['name'] == selected.value,
                              )['price'] *
                          months /
                          3)
                      .round(),
            }),
          ),
      ];
    }
    if (page == 'checkout') {
      final coupon = useTextEditingController(),
          promo = useState(false),
          method = useState('UPI'),
          id = useRef(requestId()),
          paid = useState(false),
          checkoutBusy = useState(false);
      final base = args['base'] as int,
          net = (base * (promo.value ? 0.9 : 1)).round(),
          amount = args['kind'] == 'plan'
              ? (base * (promo.value ? 0.9 : 1) * 1.18).round()
              : base;
      return [
        h('Checkout'),
        surfaceCard(
          Column(
            children: [
              ListTile(
                title: Text(args['item'] ?? 'Store order'),
                trailing: Text('₹$base'),
              ),
              if (promo.value)
                ListTile(
                  title: const Text('Coupon NEWYEAR10'),
                  trailing: Text('−₹${base - net}'),
                ),
              if (args['kind'] == 'plan')
                ListTile(
                  title: const Text('GST (18%)'),
                  trailing: Text('₹${amount - net}'),
                ),
              const Divider(),
              ListTile(
                title: const Text('Total'),
                trailing: Text(
                  '₹$amount',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        if (args['kind'] == 'plan')
          TextField(
            controller: coupon,
            decoration: InputDecoration(
              labelText: 'Coupon code',
              suffixIcon: TextButton(
                onPressed: () {
                  promo.value = coupon.text.trim().toUpperCase() == 'NEWYEAR10';
                  say(promo.value ? 'Coupon applied' : 'Unknown coupon');
                },
                child: const Text('Apply'),
              ),
            ),
          ),
        eyebrow('Pay with'),
        for (final name in ['UPI', 'Credit / Debit card', 'Net banking', 'EMI'])
          surfaceCard(
            RadioListTile(
              value: name,
              groupValue: method.value,
              onChanged: (v) => method.value = v!,
              title: Text(name),
            ),
            padding: EdgeInsets.zero,
            border: method.value == name ? gold : null,
          ),
        if (paid.value)
          btn('View payments & invoices', () => open('payments'))
        else
          btn(
            checkoutBusy.value
                ? 'Opening checkout…'
                : m.sample
                ? 'Sample payment · ₹$amount'
                : 'Pay ₹$amount',
            () async {
              if (checkoutBusy.value) return;
              checkoutBusy.value = true;
              try {
                if (m.sample) {
                  if (await confirm(
                    'Sample checkout',
                    'Record a sample purchase for ₹$amount? No money will be charged.',
                  )) {
                    await act('samplePurchase', {
                      ...args,
                      'item': args['item'] ?? 'Store order',
                      'amount': amount,
                    });
                    paid.value = true;
                  }
                } else {
                  final url = await m.checkout({
                    ...args,
                    'coupon': promo.value ? 'NEWYEAR10' : '',
                    'requestId': id.value,
                  });
                  final uri = Uri.parse(url);
                  ensure(uri.scheme == 'https', 'Invalid payment URL.');
                  ensure(
                    await launchUrl(uri, mode: LaunchMode.externalApplication),
                    'Unable to open payment provider.',
                  );
                }
              } finally {
                if (ctx.mounted) checkoutBusy.value = false;
              }
            },
          ),
        if (!m.sample) ...[
          note('Choose your final payment method in the secure checkout.'),
          btn('Refresh payment status', () async {
            await m.refresh();
            if (ctx.mounted) open('payments');
          }),
        ],
      ];
    }
    if (page == 'payments')
      return [
        h('Payments'),
        pairCards([
          ('Membership', d['plan'] == '' ? '—' : d['plan']),
          ('Valid until', d['expires'] == '' ? '—' : d['expires']),
        ]),
        btn(
          d['frozen'] != null && d['frozen'] != false
              ? 'Unfreeze membership'
              : 'Freeze membership',
          () async {
            if (await confirm(
              'Change membership status?',
              'Your access and bookings depend on your membership status.',
            ))
              await act('freeze');
          },
        ),
        row('Choose or renew a plan', 'plans'),
        SwitchListTile(
          title: const Text('Auto-renew membership'),
          subtitle: Text(
            m.sample
                ? 'Sample billing preference'
                : 'Requires authorization with the payment provider',
          ),
          value: [
            'active',
            'authenticated',
            'created',
          ].contains(d['autoRenew']),
          onChanged: (enabled) => memberTry(ctx, () async {
            if (!await confirm(
              enabled
                  ? 'Enable automatic renewal?'
                  : 'Cancel automatic renewal?',
              enabled
                  ? 'Review and authorize the recurring charge in checkout.'
                  : 'Future recurring charges will be cancelled.',
            ))
              return;
            final url = await m.renewal(enabled);
            if (url != null) {
              final uri = Uri.parse(url);
              ensure(uri.scheme == 'https', 'Invalid payment URL.');
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }),
        ),
        eyebrow('History'),
        if (m.records('invoices').isEmpty) note('No settled payments yet.'),
        for (final i in m.records('invoices'))
          surfaceCard(
            actionRow(
              '${i['name']} · ₹${i['amount']}',
              () => memberTry(ctx, () => invoice(i)),
              sub: '${i['day']}  ·  ${i['id']}',
              end: 'Invoice',
            ),
          ),
      ];
    if (page == 'store') {
      final search = useState(''),
          cat = useState('All'),
          cart = useState(<String, int>{});
      final products = m.items('products'),
          total = products.fold<int>(
            0,
            (t, p) => t + (cart.value[p['name']] ?? 0) * (p['price'] as int),
          );
      return [
        h('Gym store'),
        TextField(
          onChanged: (v) => search.value = v.toLowerCase(),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search products',
          ),
        ),
        pillChoices(
          ['All', 'Supplements', 'Gear', 'Apparel'],
          cat.value,
          (v) => cat.value = v,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in products.where(
              (p) =>
                  (cat.value == 'All' || cat.value == p['category']) &&
                  p['name'].toString().toLowerCase().contains(search.value),
            ))
              SizedBox(
                width: math.min(255, (MediaQuery.sizeOf(ctx).width - 51) / 2),
                child: surfaceCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heroPanel(
                        Icon(
                          p['category'] == 'Gear'
                              ? Icons.sports_gymnastics
                              : Icons.inventory_2_outlined,
                          color: gold,
                          size: 35,
                        ),
                        height: 76,
                      ),
                      gap(7),
                      Text(
                        p['name'],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text('₹${p['price']}'),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Remove one',
                            onPressed: (cart.value[p['name']] ?? 0) > 0
                                ? () {
                                    final next = {...cart.value};
                                    next[p['name']] = next[p['name']]! - 1;
                                    if (next[p['name']] == 0)
                                      next.remove(p['name']);
                                    cart.value = next;
                                  }
                                : null,
                            icon: const Icon(Icons.remove, size: 15),
                          ),
                          Text('${cart.value[p['name']] ?? 0}'),
                          IconButton(
                            tooltip: 'Add one',
                            onPressed: () => cart.value = {
                              ...cart.value,
                              p['name']: math.min(
                                20,
                                (cart.value[p['name']] ?? 0) + 1,
                              ),
                            },
                            icon: const Icon(Icons.add, size: 15),
                          ),
                        ],
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(8),
                ),
              ),
          ],
        ),
        if (products.isEmpty) note('No products listed.'),
        if (total > 0)
          btn(
            'Checkout · ₹$total',
            () => open('checkout', {
              'kind': 'store',
              'item': 'Store order',
              'base': total,
              'cart': cart.value,
            }),
          ),
      ];
    }
    final dayOffset = useState(page == 'Classes' ? 0 : 1),
        filter = useState('All'),
        ptTime = useState('07:00'),
        remind = useState(d['settings']?['classReminders']!=false);
    final chosenDay = args['day'] as String? ?? valueDay(dayOffset.value);
    Widget dates() => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                selected: dayOffset.value == i,
                label: Text(
                  DateFormat('EEE d').format(DateTime.parse(valueDay(i))),
                ),
                showCheckmark: false,
                onSelected: (_) => dayOffset.value = i,
              ),
            ),
        ],
      ),
    );
    if (page == 'Classes')
      return [
        h(tr('Classes', 'ക്ലാസുകൾ')),
        dates(),
        pillChoices(
          ['All', 'Yoga', 'HIIT', 'Zumba', 'Spin'],
          filter.value,
          (v) => filter.value = v,
        ),
        for (final c in classes.where(
          (v) => filter.value == 'All' || filter.value == v['type'],
        ))
          surfaceCard(
            actionRow(
              c['name'],
              () => open('class', {'id': c['id'], 'day': chosenDay}),
              sub:
                  '${c['time']} · ${c['mins']}m  |  Coach ${c['coach']} · ${c['place']}',
              end:
                  d['bookings']['class|${c['id']}|$chosenDay|${c['time']}'] ??
                  'View',
            ),
          ),
        if (classes.isEmpty) note('No classes have been published.'),
        row('Personal training', 'trainer'),
      ];
    if (classes.isEmpty)
      return [
        h('Trainers'),
        note('No trainers have been scheduled yet.'),
        row('Contact the gym', 'support'),
      ];
    final c = classes.firstWhere(
          (c) => c['id'] == args['id'],
          orElse: () => classes.first,
        ),
        pt = page == 'trainer',
        time = pt ? ptTime.value : c['time'],
        slot = [
          pt ? 'pt' : 'class',
          pt ? c['coach'] : c['id'],
          chosenDay,
          time,
        ].join('|'),
        reserved = d['bookings'][slot];
    Future<void> reserve() async {
      final op = reserved == null ? 'book' : 'cancel';
      if (await confirm(
        reserved == null ? 'Reserve this session?' : 'Cancel reservation?',
        '${pt ? 'PT with ' + c['coach'] : c['name']} · $chosenDay · $time',
      )) {
        await act(op, {
          'kind': pt ? 'pt' : 'class',
          'item': c['id'],
          'day': chosenDay,
          'time': time,
        });
        if (op == 'cancel' && !pt) await cancelClassReminder(m, slot);
      }
    }

    if (pt)
      return [
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: gold,
            child: Text(c['coach'].toString()[0], style: editorial(30)),
          ),
        ),
        Center(child: h('Coach ${c['coach']}')),
        Center(child: note('${c['type']} · Personal training')),
        eyebrow('Book a PT session'),
        dates(),
        pillChoices(
          ['06:00', '07:00', '08:00', '17:00', '18:00', '19:00'],
          ptTime.value,
          (v) => ptTime.value = v,
        ),
        surfaceCard(Text('PT credits remaining  ·  ${d['pt']}')),
        btn(reserved == null ? 'Book $time' : 'Cancel PT session', reserve),
        row('Chat with trainer', 'chat'),
      ];
    return [
      heroPanel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            note(c['type']),
            Text(c['name'], style: editorial(30)),
          ],
        ),
        height: 128,
      ),
      pairCards([
        ('Duration', "${c['mins']} min"),
        ('Capacity', "${c['capacity']}"),
        ('Time', time),
      ]),
      surfaceCard(
        actionRow(
          'Coach ${c['coach']}',
          () => open('trainer', {'id': c['id']}),
          sub: c['place'],
          end: 'Profile',
        ),
      ),
      eyebrow('Bring along'),
      note('Towel   ·   Water bottle   ·   Training shoes'),
      SwitchListTile(
        title: const Text('Remind me 30 min before'),
        value: remind.value,
        onChanged: (v) => remind.value = v,
      ),
      btn(
        reserved == null ? 'Book seat · $time' : '$reserved · Cancel',
        () async {
          await reserve();
          if (remind.value && d['bookings'][slot] == 'Booked' && ctx.mounted)
            await scheduleClassReminder(m, slot, c['name']);
        },
      ),
      note('Free cancellation up to 2 hours before the class.'),
    ];
  }
}
