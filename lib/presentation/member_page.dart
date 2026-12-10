part of 'gym_app.dart';

const _tabs = ['Home', 'Classes', 'Workout', 'Progress', 'Profile'];
const _icons = [
  Icons.home_outlined,
  Icons.calendar_month_outlined,
  Icons.fitness_center,
  Icons.show_chart,
  Icons.person_outline,
];

class MemberPage extends HookConsumerWidget {
  final MemberPortal model;
  final String section;
  final MemberJson args;
  final Future<void> Function()? onLogout, onContinue;
  const MemberPage(
    this.model, {
    super.key,
    this.section = 'Home',
    this.args = const {},
    this.onLogout,
    this.onContinue,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useListenable(model);
    final tab = useState(section);
    final dark = model.data['settings']?['dark'] == true;
    return Theme(
      data: ironTheme(dark),
      child: Builder(
        builder: (ctx) {
          void open(String dest, [MemberJson extra = const {}]) {
            Navigator.of(ctx).push(
              MaterialPageRoute<void>(
                builder: (_) => MemberPage(
                  model,
                  section: dest,
                  args: extra,
                  onLogout: onLogout,
                ),
              ),
            );
          }

          void voice() => Navigator.of(
            ctx,
          ).push(MaterialPageRoute<void>(builder: (_) => MemberVoice(model)));
          final main = _tabs.contains(section);
          final ml = model.data['settings']?['language'] == 'മലയാളം';
          final nav = ml
              ? ['ഹോം', 'ക്ലാസുകൾ', 'വർക്കൗട്ട്', 'പുരോഗതി', 'പ്രൊഫൈൽ']
              : _tabs;
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !main && section != 'goals',
              title: main && tab.value == 'Home'
                  ? Row(
                      children: [
                        const CircleAvatar(radius: 14, backgroundColor: gold),
                        wide(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ml ? 'സ്വാഗതം' : 'Welcome back',
                                style: detail(11),
                              ),
                              Text(
                                '${model.data['name']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : null,
              actions: [
                if (section != 'goals') ...[
                  IconButton(
                    tooltip: 'Voice assistant',
                    icon: const Icon(Icons.graphic_eq),
                    onPressed: voice,
                  ),
                  if (main)
                    IconButton(
                      tooltip: 'Notifications',
                      icon: const Icon(Icons.notifications_outlined),
                      onPressed: () => open('notifications'),
                    ),
                  if (!model.sample)
                    IconButton(
                      tooltip: 'Refresh records',
                      onPressed: () => memberTry(ctx, model.refresh),
                      icon: const Icon(Icons.refresh),
                    ),
                ],
              ],
            ),
            bottomNavigationBar: main
                ? SafeArea(
                    minimum: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                    child: Container(
                      decoration: BoxDecoration(
                        color: charcoal,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          for (int i = 0; i < _tabs.length; i++)
                            Expanded(
                              child: Semantics(
                                selected: tab.value == _tabs[i],
                                button: true,
                                child: InkWell(
                                  onTap: () => tab.value = _tabs[i],
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _icons[i],
                                          color: tab.value == _tabs[i]
                                              ? gold
                                              : white70,
                                          size: 22,
                                        ),
                                        Text(
                                          nav[i],
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: tab.value == _tabs[i]
                                                ? gold
                                                : white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                : null,
            body: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 610),
                  child: _MemberBody(
                    key: ValueKey(tab.value),
                    model: model,
                    section: tab.value,
                    args: args,
                    open: open,
                    voice: voice,
                    onLogout: onLogout,
                    onContinue: onContinue,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

const white70 = Colors.white70;
typedef OpenMemberPage = void Function(String page, [MemberJson args]);

class _MemberBody extends HookConsumerWidget {
  final MemberPortal model;
  final String section;
  final MemberJson args;
  final OpenMemberPage open;
  final VoidCallback voice;
  final Future<void> Function()? onLogout, onContinue;
  const _MemberBody({
    super.key,
    required this.model,
    required this.section,
    required this.args,
    required this.open,
    required this.voice,
    this.onLogout,
    this.onContinue,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = _MemberView(
      context,
      ref,
      model,
      section,
      args,
      open,
      voice,
      onLogout,
      onContinue,
    );
    final body = switch (section) {
      'Home' ||
      'goals' ||
      'Profile' ||
      'privacy' ||
      'devices' ||
      'settings' ||
      'support' ||
      'notifications' ||
      'rewards' ||
      'challenges' ||
      'chat' => p.account(),
      'Classes' ||
      'class' ||
      'trainer' ||
      'plans' ||
      'checkout' ||
      'payments' ||
      'store' ||
      'attendance' ||
      'pass' => p.club(),
      _ => p.training(),
    };
    return ListView(
      key: PageStorageKey(section),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        if (model.busy) const LinearProgressIndicator(color: gold),
        ...body.map(
          (w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
        ),
      ],
    );
  }
}

class _MemberView {
  final BuildContext ctx;
  final WidgetRef ref;
  final MemberPortal m;
  final String page;
  final MemberJson args;
  final OpenMemberPage open;
  final VoidCallback voice;
  final Future<void> Function()? logout, advance;
  _MemberView(
    this.ctx,
    this.ref,
    this.m,
    this.page,
    this.args,
    this.open,
    this.voice,
    this.logout,
    this.advance,
  );
  MemberJson get d => m.data;
  String get today => m.today;
  bool get dark => Theme.of(ctx).brightness == Brightness.dark;
  String tr(String en, String ml) =>
      d['settings']?['language'] == 'മലയാളം' ? ml : en;
  String label(String s) => tr(s, memberMalayalam[s.toLowerCase()] ?? s);
  Widget h(String s) =>
      Text(label(s), style: editorial(30, color: dark ? white : charcoal));
  Widget note(String s) =>
      Text(s, style: detail(13, dark ? Colors.white70 : taupe));
  Widget btn(String caption, FutureOr<void> Function() fn) => FilledButton(
    onPressed: m.busy
        ? null
        : () => memberTry(ctx, () async {
            await fn();
          }),
    child: Text(label(caption)),
  );
  Widget row(String name, String dest, {String sub = '', IconData? icon}) =>
      actionRow(label(name), () => open(dest), sub: sub, iconData: icon);
  Future<void> act(String op, [MemberJson a = const {}]) => m.change(op, a);
  Future<bool> confirm(String title, String body) async =>
      await showDialog<bool>(
        context: ctx,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false;
  Future<Map<String, String>?> form(
    String title,
    List<String> labels, {
    List<String> values = const [],
    bool secret = false,
  }) async {
    final result = {
      for (int i = 0; i < labels.length; i++)
        labels[i]: i < values.length ? values[i] : '',
    };
    return showDialog<Map<String, String>>(
      context: ctx,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final f in labels)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextFormField(
                  initialValue: result[f],
                  obscureText: secret,
                  enableSuggestions: !secret,
                  autocorrect: !secret,
                  decoration: InputDecoration(labelText: f),
                  onChanged: (v) => result[f] = secret ? v : v.trim(),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, result),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String valueDay(int offset) =>
      fitnessDay(DateTime.now().add(Duration(days: offset)));
  Widget group(List<Widget> rows) => surfaceCard(Column(children: rows));
  String get firstName => d['name'].toString().split(' ').first;
  num get weight =>
      (m.records('metrics').lastOrNull?['weight'] ?? d['weight'] ?? 0) as num;
  int get kcal => m
      .records('meals')
      .where((x) => x['day'] == today)
      .fold(0, (v, x) => v + (x['kcal'] as int));
  Future<void> invoice(MemberJson i) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(m.brand['name']),
            pw.Text(m.sample ? 'Sample receipt' : 'Payment receipt'),
            pw.SizedBox(height: 22),
            for (final s in [
              'Reference: ${i['id']}',
              'Member: ${d['name']}',
              'Date: ${i['day']}',
              'Item: ${i['name']}',
              'Total: INR ${i['amount']}',
            ])
              pw.Text(s),
          ],
        ),
      ),
    );
    await ref
        .read(deviceProvider)
        .saveFile(
          Attachment(
            'Receipt-${i['id']}.pdf',
            'application/pdf',
            await pdf.save(),
          ),
        );
  }
}
