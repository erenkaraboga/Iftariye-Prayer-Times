import 'dart:math';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/religious_days.dart';
import '../models.dart';
import 'home_page.dart' show daysBetween;
import 'theme.dart';

class FastPage extends StatefulWidget {
  const FastPage({super.key, required this.state});

  final AppState state;

  @override
  State<FastPage> createState() => _FastPageState();
}

class _FastPageState extends State<FastPage> {
  late DateTime _month = () {
    final t = todayInTurkey(widget.state.now);
    return DateTime(t.year, t.month);
  }();

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final t = Theme.of(context), c = t.colorScheme;
    final today = todayInTurkey(s.now);
    final r = upcomingRamadan(today);
    final first = r == null ? null : DateTime.parse(r.first);
    final last = r == null ? null : DateTime.parse(r.last);
    final length = DateTime(_month.year, _month.month + 1, 0).day;
    final blanks = _month.weekday - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Oruç')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              if (first != null && last != null) ...[
                Text(
                  today.isBefore(first)
                      ? 'Ramazana ${daysBetween(today, first)} gün'
                      : 'Ramazanın ${daysBetween(first, today) + 1}. günü',
                  style: t.textTheme.titleLarge,
                ),
                SizedBox(
                  height: 78,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _StringPainter([
                      for (var i = 0; i <= daysBetween(first, last); i++)
                        s.fasts[dateKey(
                          DateTime(first.year, first.month, first.day + i),
                        )],
                    ], c.outlineVariant),
                  ),
                ),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('MMMM y', 'tr').format(_month),
                      style: t.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Önceki ay',
                    onPressed: () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Sonraki ay',
                    onPressed:
                        _month.isBefore(DateTime(today.year, today.month))
                        ? () => setState(
                            () => _month = DateTime(
                              _month.year,
                              _month.month + 1,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              GridView.count(
                padding: EdgeInsets.zero,
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final d in ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'])
                    Center(
                      child: Text(
                        d,
                        style: TextStyle(color: c.onSurfaceVariant),
                      ),
                    ),
                  for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
                  for (var d = 1; d <= length; d++)
                    _DayCell(
                      date: DateTime(_month.year, _month.month, d),
                      today: today,
                      state: s,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Güne dokunun: bir kez tuttum, iki kez kazaya kaldı.',
                style: TextStyle(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  _Total(s.keptCount, 'tutulan', c.primary),
                  const SizedBox(width: 36),
                  _Total(s.owedCount, 'kaza borcu', c.error),
                ],
              ),
              if (s.owedCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      s.settleOwed();
                    },
                    child: const Text('Bir kaza orucu tuttum'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.count, this.label, this.color);

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        '$count',
        style: Theme.of(context).textTheme.headlineLarge
            ?.copyWith(color: color),
      ),
      const SizedBox(width: 8),
      Text(label),
    ],
  );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.today,
    required this.state,
  });

  final DateTime date, today;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final key = dateKey(date);
    final mark = state.fasts[key];
    final future = date.isAfter(today);
    final label = DateFormat('d MMMM', 'tr').format(date);
    return Semantics(
      button: !future,
      label: switch (mark) {
        Fast.kept => '$label, tutuldu',
        Fast.owed => '$label, kazaya kaldı',
        null => label,
      },
      excludeSemantics: true,
      onTap: future ? null : () => state.cycleFast(key),
      child: InkResponse(
        excludeFromSemantics: true,
        onTap: future
            ? null
            : () {
                HapticFeedback.selectionClick();
                state.cycleFast(key);
              },
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            width: mark == null ? 34 : 38,
            height: mark == null ? 34 : 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: switch (mark) {
                Fast.kept => Mahya.bulb,
                Fast.owed => Mahya.coral,
                null => Colors.transparent,
              },
              border: Border.all(
                color: date == today && mark == null
                    ? c.primary
                    : Colors.transparent,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Mahya.bulb.withValues(
                    alpha: mark == Fast.kept ? 0.55 : 0,
                  ),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontWeight: mark == null ? FontWeight.w500 : FontWeight.w700,
                color: mark != null
                    ? Mahya.night
                    : future
                    ? c.onSurfaceVariant.withValues(alpha: 0.5)
                    : c.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ramazan'ın her günü ipte bir ampul.
class _StringPainter extends CustomPainter {
  _StringPainter(this.days, this.off);

  final List<Fast?> days;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    double y(double x) => 14 + 32 * sin(pi * x / size.width);
    final rope = Path()..moveTo(0, y(0));
    for (var i = 1; i <= 40; i++) {
      final x = size.width * i / 40;
      rope.lineTo(x, y(x));
    }
    canvas.drawPath(
      rope,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = off,
    );
    for (var i = 0; i < days.length; i++) {
      final x = size.width * (i + 0.5) / days.length;
      final p = Offset(x, y(x) + 6);
      if (days[i] != null) {
        final color = days[i] == Fast.kept ? Mahya.bulb : Mahya.coral;
        canvas.drawCircle(p, 9, Paint()..color = color.withValues(alpha: 0.28));
        canvas.drawCircle(p, 4.6, Paint()..color = color);
      } else {
        canvas.drawCircle(p, 3.6, Paint()..color = off);
      }
    }
  }

  @override
  bool shouldRepaint(_StringPainter old) => true;
}
