import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

typedef NavItem = ({IconData icon, String label});

/// Alt menü. Seçili sekmenin arkasında sivri bir cami kemeri durur ve
/// sekmeden sekmeye kayar. Düz renktir; gölge ya da ışıma yoktur.
class ArchNav extends StatelessWidget {
  const ArchNav({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  static const height = 78.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFF263069),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, 0, 8, bottom > 0 ? bottom : 6),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                height: height,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: index.toDouble()),
                  duration: reduceMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, at, _) => CustomPaint(
                    painter: _ArchPainter(at, items.length),
                    child: Row(
                      children: [
                        for (final (i, item) in items.indexed)
                          Expanded(
                            child: _Item(
                              item: item,
                              selected: i == index,
                              level: (1 - (at - i).abs()).clamp(0.0, 1.0),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onSelect(i);
                              },
                            ),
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
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.selected,
    required this.level,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final double level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(const Color(0xFFD5DBF7), Mahya.night, level);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Column(
            children: [
              Icon(item.icon, size: 25, color: color),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchPainter extends CustomPainter {
  _ArchPainter(this.at, this.count);

  final double at;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / count;
    final x = (at + 0.5) * cell;
    final half = (cell / 2 - 2).clamp(0.0, 40.0);
    const top = 6.0, shoulder = 34.0, r = 10.0;
    final bottom = size.height - 4;
    canvas.drawPath(
      Path()
        ..moveTo(x, top)
        ..cubicTo(
          x + half * 0.3,
          top + 9,
          x + half,
          top + 10,
          x + half,
          shoulder,
        )
        ..lineTo(x + half, bottom - r)
        ..quadraticBezierTo(x + half, bottom, x + half - r, bottom)
        ..lineTo(x - half + r, bottom)
        ..quadraticBezierTo(x - half, bottom, x - half, bottom - r)
        ..lineTo(x - half, shoulder)
        ..cubicTo(x - half, top + 10, x - half * 0.3, top + 9, x, top)
        ..close(),
      Paint()..color = const Color(0xFF7FDAD5),
    );
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.at != at || old.count != count;
}
