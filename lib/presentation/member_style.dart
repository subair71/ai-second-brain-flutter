part of 'gym_app.dart';

const ivory = Color(0xfffaf8f3),
    charcoal = Color(0xff191816),
    gold = Color(0xffb3945e),
    sand = Color(0xffebe4d7),
    taupe = Color(0xff726e65);
TextStyle editorial(double size, {Color color = charcoal}) => TextStyle(
  fontFamily: 'IronSerif',
  fontSize: size,
  fontWeight: FontWeight.w700,
  height: 1.15,
  letterSpacing: -.7,
  color: color,
);
TextStyle detail([double size = 14, Color color = taupe]) =>
    TextStyle(fontSize: size, color: color, height: 1.45);
ThemeData ironTheme([bool dark = false]) => ThemeData(
  useMaterial3: true,
  brightness: dark ? Brightness.dark : Brightness.light,
  fontFamily: 'IronSans',
  colorScheme: ColorScheme.fromSeed(
    seedColor: gold,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? gold : charcoal,
    secondary: gold,
    surface: dark ? const Color(0xff242320) : Colors.white,
  ),
  scaffoldBackgroundColor: dark ? charcoal : ivory,
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? charcoal : ivory,
    surfaceTintColor: Colors.transparent,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: dark ? const Color(0xff302f2a) : Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: sand),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: charcoal,
      foregroundColor: white,
      minimumSize: const Size(40, 48),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(
        fontFamily: 'IronSans',
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
);
Widget surfaceCard(
  Widget child, {
  EdgeInsets padding = const EdgeInsets.all(16),
  Color? color,
  Color? border,
}) => Builder(
  builder: (ctx) => SizedBox(
    width: double.infinity,
    child: Material(
      elevation: 1,
      shadowColor: charcoal.withValues(alpha: .12),
      color: color ?? Theme.of(ctx).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: border ?? sand.withValues(alpha: .6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  ),
);
Widget eyebrow(String text) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 7),
  child: Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 11,
      letterSpacing: 1.7,
      fontWeight: FontWeight.w600,
    ),
  ),
);
Widget heroPanel(Widget child, {bool dark = false, double? height}) =>
    Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: dark ? charcoal : sand,
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _HaloPainter(dark))),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );

class _HaloPainter extends CustomPainter {
  final bool dark;
  _HaloPainter(this.dark);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          colors: dark
              ? [charcoal, const Color(0xff514b3f)]
              : [const Color(0xffeee6d8), const Color(0xffdfd1b9)],
        ).createShader(Offset.zero & s),
    );
    c.drawCircle(
      Offset(s.width * .9, s.height * .92),
      s.height * .57,
      Paint()..color = white.withValues(alpha: dark ? 0.08 : 0.3),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter p) => dark != p.dark;
}

class _Trend extends CustomPainter {
  final List<double> points;
  _Trend(this.points);
  @override
  void paint(Canvas c, Size s) {
    if (points.isEmpty) return;
    final lo = points.reduce(math.min) - .2, hi = points.reduce(math.max) + .2;
    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = s.width * i / math.max(1, points.length - 1),
          y = (hi - points[i]) / (hi - lo) * s.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    c.drawPath(
      Path.from(path)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gold.withValues(alpha: .35), gold.withValues(alpha: 0)],
        ).createShader(Offset.zero & s),
    );
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = gold,
    );
  }

  @override
  bool shouldRepaint(_Trend p) => true;
}

Widget actionRow(
  String title,
  VoidCallback tap, {
  String sub = '',
  IconData? iconData,
  String? end,
}) => ListTile(
  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
  leading: iconData == null ? null : Icon(iconData, color: gold),
  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
  subtitle: sub.isEmpty ? null : Text(sub),
  trailing: end == null ? const Icon(Icons.chevron_right, size: 18) : Text(end),
  onTap: tap,
);
Widget pairCards(List<(String, String)> values) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (int i = 0; i < values.length; i++) ...[
      if (i > 0) const SizedBox(width: 8),
      Expanded(
        child: surfaceCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(values[i].$1, style: detail(12)),
              const SizedBox(height: 6),
              Text(
                values[i].$2,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
        ),
      ),
    ],
  ],
);
Widget pillChoices(
  List<String> options,
  String current,
  ValueChanged<String> select,
) => Wrap(
  spacing: 6,
  runSpacing: 4,
  children: [
    for (final o in options)
      ChoiceChip(
        selected: o == current,
        showCheckmark: false,
        label: Text(o),
        selectedColor: charcoal,
        labelStyle: TextStyle(color: o == current ? white : null),
        shape: const StadiumBorder(),
        onSelected: (_) => select(o),
      ),
  ],
);
Future<void> memberTry(BuildContext ctx, Future<void> Function() fn) async {
  try {
    await fn();
  } catch (e) {
    if (ctx.mounted)
      ScaffoldMessenger.of(ctx)
          .showSnackBar(SnackBar(content: Text(cleanError(e))));
  }
}
