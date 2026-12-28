import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/religious_days.dart';
import '../models.dart';
import 'home_page.dart' show daysBetween;
import 'theme.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.state});

  final AppState state;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  int _view = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final today = todayInTurkey(s.now);
    final ramadan = upcomingRamadan(today);
    return Scaffold(
      appBar: AppBar(title: const Text('İmsakiye')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: 0, label: Text('Bu ay')),
                ButtonSegment(
                  value: 1,
                  label: Text(
                    ramadan == null
                        ? 'Ramazan'
                        : 'Ramazan ${ramadan.first.substring(0, 4)}',
                  ),
                ),
                const ButtonSegment(value: 2, label: Text('Dini günler')),
              ],
              selected: {_view},
              onSelectionChanged: (v) => setState(() => _view = v.first),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: KeyedSubtree(
                key: ValueKey(_view),
                child: switch (_view) {
                  0 => _Table(
                    days: s.days
                        .where((d) => d.date.compareTo(s.todayKey) >= 0)
                        .toList(),
                    today: s.todayKey,
                  ),
                  1 => _Table(
                    days: s.ramadan,
                    today: s.todayKey,
                    ramadan: true,
                    onRetry: s.loadRamadan,
                  ),
                  _ => _ReligiousDays(today: today),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({
    required this.days,
    required this.today,
    this.ramadan = false,
    this.onRetry,
  });

  final List<PrayerDay> days;
  final String today;
  final bool ramadan;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    if (days.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tablo henüz indirilemedi.'),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
          ],
        ),
      );
    }
    Widget row(
      List<String> cells, {
      Color? background,
      bool header = false,
      bool dim = false,
    }) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: EdgeInsets.symmetric(vertical: header ? 8 : 11, horizontal: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i == 0 ? 15 : 11,
              child: Text(
                cells[i],
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textAlign: i == 0 ? TextAlign.start : TextAlign.center,
                style: TextStyle(
                  fontSize: header ? 12 : 14,
                  fontFeatures: tabular,
                  // İmsak ve akşam: oruç tutan için asıl iki sütun
                  fontWeight: i == 1 || i == 5
                      ? FontWeight.w700
                      : FontWeight.w400,
                  color: header || dim
                      ? c.onSurfaceVariant
                      : i == 1 || i == 5
                      ? c.primary
                      : c.onSurface,
                ),
              ),
            ),
        ],
      ),
    );

    final fmt = DateFormat('d MMM', 'tr');
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              row([
                '',
                'İmsak',
                'Güneş',
                'Öğle',
                'İkindi',
                ramadan ? 'İftar' : 'Akşam',
                'Yatsı',
              ], header: true),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: 24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: days.length + 1,
                  itemBuilder: (context, i) {
                    if (i == days.length) {
                      return days.any((d) => d.approximate)
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                '~ işaretli günler hesaplanmıştır. Diyanet vakitleri yayımlandıkça kesinleşir.',
                                style: TextStyle(color: c.onSurfaceVariant),
                              ),
                            )
                          : const SizedBox.shrink();
                    }
                    final d = days[i];
                    return row(
                      [
                        '${d.approximate ? '~' : ''}${fmt.format(d.day)}',
                        ...d.times,
                      ],
                      dim: d.date.compareTo(today) < 0,
                      background: d.date == today
                          ? c.secondaryContainer
                          : i.isOdd
                          ? c.surfaceContainer
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReligiousDays extends StatelessWidget {
  const _ReligiousDays({required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final days = religiousDays
        .where((r) => r.date.compareTo(dateKey(today)) >= 0)
        .toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView.builder(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: days.length,
          itemBuilder: (context, i) {
            final r = days[i];
            final left = daysBetween(today, r.day);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Column(
                      children: [
                        Text(
                          '${r.day.day}',
                          style: t.textTheme.headlineMedium?.copyWith(
                            color: c.primary,
                          ),
                        ),
                        Text(
                          DateFormat('MMM', 'tr').format(r.day),
                          style: TextStyle(color: c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          [
                            DateFormat('EEEE', 'tr').format(r.day) +
                                (r.isNight ? ' akşamı' : ''),
                            ?r.note,
                          ].join('. '),
                          style: TextStyle(color: c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    left == 0 ? 'Bugün' : '$left gün',
                    style: TextStyle(
                      color: c.secondary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabular,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
