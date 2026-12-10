part of 'app.dart';

class GymOverview extends HookConsumerWidget {
  const GymOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(gymBranchProvider);
    final desk = ref.watch(deskProvider(Sector.gym));
    final now = DateTime.now();
    final revision = useState(0);
    useEffect(() => desk.onChange(() => revision.value++), [desk]);
    final counts = useMemoized(() => desk.gymQueueCounts(now), [
      desk,
      dayKey(now),
      revision.value,
    ]);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: night,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DateFormat('EEEE, d MMMM').format(now),
            style: const TextStyle(color: Color(0xffd2cde7), fontSize: 13),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: PopupMenuButton<GymBranch>(
              tooltip: 'Switch gym branch',
              initialValue: branch,
              onSelected: (next) =>
                  ref.read(gymBranchProvider.notifier).state = next,
              itemBuilder: (_) => [
                for (final location in GymBranch.values)
                  CheckedPopupMenuItem(
                    value: location,
                    checked: branch == location,
                    child: Text(location.title),
                  ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: txt(
                        branch.title,
                        size: 23,
                        color: white,
                        bold: true,
                      ),
                    ),
                    wide(6),
                    const Icon(Icons.expand_more_rounded, color: white),
                  ],
                ),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns =
                  constraints.maxWidth >=
                      248 * MediaQuery.textScalerOf(context).scale(1)
                  ? 2
                  : 1;
              const spacing = 8.0;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final metric in [
                    (
                      GymTopic.inside,
                      'Inside now',
                      counts.inside,
                      Icons.login_rounded,
                    ),
                    (
                      GymTopic.dues,
                      'Owe fees',
                      counts.dues,
                      Icons.account_balance_wallet_outlined,
                    ),
                    (
                      GymTopic.expiring,
                      'Expire in 7 days',
                      counts.expiring,
                      Icons.event_available_outlined,
                    ),
                    (
                      GymTopic.expired,
                      'Expired plans',
                      counts.expired,
                      Icons.event_busy_outlined,
                    ),
                  ])
                    SizedBox(
                      width: width,
                      child: Material(
                        color: Colors.white.withAlpha(20),
                        borderRadius: BorderRadius.circular(14),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => openGymMembers(queue: metric.$1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 9,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      metric.$4,
                                      color: const Color(0xffdad0ff),
                                      size: 18,
                                    ),
                                    wide(7),
                                    Flexible(
                                      child: txt(
                                        '${metric.$3}',
                                        size: 20,
                                        bold: true,
                                        color: white,
                                      ),
                                    ),
                                  ],
                                ),
                                txt(
                                  metric.$2,
                                  size: 12,
                                  color: const Color(0xffedeaf9),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
