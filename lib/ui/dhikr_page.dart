import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'theme.dart';

class DhikrPage extends StatelessWidget {
  const DhikrPage({super.key, required this.state});

  final AppState state;

  void _count() =>
      state.countDhikr() ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final n = state.dhikr, target = state.dhikrTarget;
    final inRound = n == 0 ? 0 : (n - 1) % target + 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zikirmatik'),
        actions: [
          IconButton(
            tooltip: 'Sıfırla',
            onPressed: n == 0
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    state.resetDhikr();
                  },
            icon: const Icon(Icons.restart_alt),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 33, label: Text('33')),
              ButtonSegment(value: 99, label: Text('99')),
              ButtonSegment(value: 100, label: Text('100')),
            ],
            selected: {target},
            onSelectionChanged: (v) => state.setDhikrTarget(v.first),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Say. $n',
              excludeSemantics: true,
              onTap: _count,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _count(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: n.toDouble()),
                        duration: reduceMotion(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        curve: Curves.easeOutBack,
                        builder: (context, turn, child) => CustomPaint(
                          painter: _BeadsPainter(
                            turn: turn,
                            lit: (inRound / target * 33).ceil(),
                            thread: c.outlineVariant,
                            bead: t.brightness == Brightness.dark
                                ? const Color(0xFF3B488F)
                                : const Color(0xFFB4C0EA),
                          ),
                          child: child,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$inRound',
                                  style: t.textTheme.displayLarge
                                      ?.copyWith(fontSize: 88)),
                              Text(
                                'Toplam $n, ${n ~/ target} tur',
                                style: TextStyle(
                                    color: c.onSurfaceVariant,
                                    fontFeatures: tabular),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: Text('Saymak için dokunun',
                style: TextStyle(color: c.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// 33'lük tesbih. Her sayışta bir tane alttan geçer ve yanar.
class _BeadsPainter extends CustomPainter {
  _BeadsPainter({
    required this.turn,
    required this.lit,
    required this.thread,
    required this.bead,
  });

  final double turn;
  final int lit;
  final Color thread, bead;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 33;
    final c = size.center(Offset.zero);
    final radius = size.shortestSide * 0.4;
    final r = radius * pi / count * 0.86;
    canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = thread);
    for (var i = 0; i < count; i++) {
      final a = pi / 2 + (turn - i - 1) * 2 * pi / count;
      final p = c + Offset(cos(a), sin(a)) * radius;
      final on = i < lit;
      if (on) {
        canvas.drawCircle(
            p, r * 1.75, Paint()..color = Mahya.bulb.withValues(alpha: 0.22));
      }
      canvas.drawCircle(
          p,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              colors: on
                  ? const [Mahya.bulbCore, Color(0xFFE9A63A)]
                  : [Color.lerp(bead, Colors.white, 0.35)!, bead],
            ).createShader(Rect.fromCircle(center: p, radius: r)));
    }
  }

  @override
  bool shouldRepaint(_BeadsPainter old) =>
      old.turn != turn || old.lit != lit || old.bead != bead;
}
