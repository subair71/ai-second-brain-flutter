part of 'gym_app.dart';

class MemberAdmin extends HookWidget {
  final GymConnection connection;
  const MemberAdmin(this.connection, {super.key});
  @override
  Widget build(BuildContext context) {
    final snapshot = useState<MemberJson?>(null),
        error = useState(''),
        working = useState(false),
        scan = useTextEditingController();
    Future<MemberJson> api(String name, [MemberJson? body]) async {
      final uri = Uri.parse(connection.url).resolve('/v2/owner/$name');
      ensure(uri.scheme == 'https', 'Use HTTPS.');
      final request = http.Request(body == null ? 'GET' : 'POST', uri)
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': 'Bearer ${connection.token}',
          'Content-Type': 'application/json',
        });
      if (body != null) request.body = jsonEncode(body);
      final client = http.Client();
      try {
        final res = await client
            .send(request)
            .then(http.Response.fromStream)
            .timeout(const Duration(seconds: 20));
        final data = jsonDecode(res.body) as MemberJson;
        if (res.statusCode != 200)
          throw FormatException(data['error'] ?? 'Gym unavailable.');
        return data;
      } finally {
        client.close();
      }
    }

    Future<void> load() async {
      try {
        final data = await api('members');
        if (context.mounted) {
          snapshot.value = data;
          error.value = '';
        }
      } catch (e) {
        if (context.mounted) error.value = cleanError(e);
      }
    }

    useEffect(() {
      load();
      return null;
    }, []);
    Future<void> redeem(String value) async {
      if (working.value || value.trim().isEmpty) return;
      working.value = true;
      try {
        final data = await api('scan', {'code': value.trim()});
        if (context.mounted) {
          scan.clear();
          say('${data['name']} · ${data['status']}');
          await load();
        }
      } finally {
        if (context.mounted) working.value = false;
      }
    }

    final members = snapshot.value?['members'] as List? ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Member operations')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('Dashboard', style: editorial(30)),
          gap(),
          pairCards([
            ('Portal members', '${members.length}'),
            ('Settled revenue', '₹${snapshot.value?['revenue'] ?? 0}'),
          ]),
          eyebrow('Entrance check-in'),
          OutlinedButton.icon(
            onPressed: working.value
                ? null
                : () => memberTry(context, () async {
                    final code = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(builder: (_) => const _ScanPass()),
                    );
                    if (code != null) await redeem(code);
                  }),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan member QR'),
          ),
          TextField(
            controller: scan,
            decoration: InputDecoration(
              labelText: 'Or enter pass code',
              suffixIcon: IconButton(
                icon: const Icon(Icons.check),
                onPressed: () => memberTry(context, () => redeem(scan.text)),
              ),
            ),
          ),
          if (error.value.isNotEmpty) Text(error.value),
          TextButton(onPressed: load, child: const Text('Refresh')),
          eyebrow('Trainer messages & support'),
          for (final m in members)
            surfaceCard(
              ExpansionTile(
                title: Text(m['name']),
                subtitle: Text(m['id']),
                children: [
                  for (final msg in [...m['messages'], ...m['tickets']])
                    ListTile(
                      title: Text(msg['text']),
                      subtitle: Text(msg['from'] ?? 'Member'),
                    ),
                  TextButton(
                    onPressed: () => memberTry(context, () async {
                      String reply = '';
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Reply to member'),
                          content: TextField(onChanged: (v) => reply = v),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Send'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && reply.trim().isNotEmpty) {
                        await api('reply', {'member': m['id'], 'text': reply});
                        await load();
                      }
                    }),
                    child: const Text('Reply'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ScanPass extends HookWidget {
  const _ScanPass();
  @override
  Widget build(BuildContext context) {
    final used = useRef(false);
    return Scaffold(
      appBar: AppBar(title: const Text('Scan gym pass')),
      body: MobileScanner(
        onDetect: (capture) {
          final value = capture.barcodes.firstOrNull?.rawValue;
          if (!used.value && value != null) {
            used.value = true;
            Navigator.pop(context, value);
          }
        },
      ),
    );
  }
}
