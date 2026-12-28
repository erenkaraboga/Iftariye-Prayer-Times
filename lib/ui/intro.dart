import 'package:material_ui/material_ui.dart';

import 'crescent.dart';
import 'theme.dart';

/// Açılış: sistem splash'indeki sönük hilalin ışıkları sırayla yanar,
/// sonra ışık büyüyüp ana ekrana karışır. Dokununca atlanır.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});

  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
  );
  late final _lit = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.52, curve: Curves.easeInOut),
  );
  late final _name = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.34, 0.6, curve: Curves.easeOutCubic),
  );
  late final _leave = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.72, 1, curve: Curves.easeInCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed) reduceMotion(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child!,
          if (!_c.isCompleted)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  _c.animateTo(1, duration: const Duration(milliseconds: 250)),
              child: Opacity(
                opacity: 1 - _leave.value,
                child: ColoredBox(
                  color: Mahya.night,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 1 + 2.6 * _leave.value,
                        child: CustomPaint(
                          size: const Size.square(288),
                          painter: CrescentPainter(_lit, radius: 64),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(0, 122 + 14 * (1 - _name.value)),
                        child: Opacity(
                          opacity: _name.value,
                          child: const Text(
                            'İftariye',
                            style: TextStyle(
                              fontFamily: Mahya.display,
                              fontSize: 34,
                              color: Mahya.bulbCore,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
