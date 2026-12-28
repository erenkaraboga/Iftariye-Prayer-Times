import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/qibla.dart';
import 'crescent.dart';
import 'mahya_text.dart';
import 'qibla_page.dart';
import 'sky.dart';
import 'tesbih.dart';
import 'theme.dart';

/// İlk açılış: üç sayfa, tek gökyüzü. Sayfa kaydıkça güneş batar, gece olur.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.state});

  final AppState state;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding>
    with SingleTickerProviderStateMixin {
  static const _texts = [
    (
      'Vakitler minareler arasında',
      'İftara ve namaza ne kadar kaldığını mahya ışıklarıyla, uzaktan bile '
          'okunacak büyüklükte görün. Vakitler Diyanet’ten gelir.',
    ),
    (
      'Tesbih ve pusula yanınızda',
      'Zikrinizi çekip kaydedin, kıbleyi bulun, tuttuğunuz ve kazaya kalan '
          'oruçları işaretleyin.',
    ),
    (
      'Vakti size haber verelim',
      'İftar yaklaşırken, vakit girince ve gün içinde bir ayet ya da hadisle. '
          'İstediğinizi ayarlardan kapatabilirsiniz.',
    ),
  ];

  /// Her sayfada saatin kaç olduğu, dakika cinsinden (güneş 19:00'da batar)
  static const _minutes = [18 * 60.0 + 12, 19 * 60.0 + 4, 21 * 60.0 + 30];

  final _pages = PageController();
  late final _sky = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
  int _page = 0;
  bool _busy = false;

  bool get _last => _page == _texts.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduceMotion(context) ? _sky.stop() : _sky.repeat();
  }

  @override
  void dispose() {
    _pages.dispose();
    _sky.dispose();
    super.dispose();
  }

  void _go(int page) => reduceMotion(context)
      ? _pages.jumpToPage(page)
      : unawaited(
          _pages.animateToPage(
            page,
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOutCubic,
          ),
        );

  Future<void> _finish({required bool notify}) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (notify) {
      try {
        await widget.state.notifications?.requestPermission();
        await widget.state.refreshPermissions();
      } catch (e) {
        debugPrint('Bildirim izni istenemedi: $e');
      }
    }
    await widget.state.finishWelcome();
  }

  SkyLook _look(double page) {
    final i = page.floor().clamp(0, _minutes.length - 2);
    final m = _minutes[i] + (_minutes[i + 1] - _minutes[i]) * (page - i);
    // Gökyüzü saati Türkiye saatinden (UTC+3) okur.
    return SkyLook.at(
      null,
      DateTime.utc(2027, 2, 8).add(Duration(seconds: ((m - 180) * 60).round())),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _page == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_busy) _go(_page - 1);
    },
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) => _layout(context, box.biggest),
        ),
      ),
    ),
  );

  Widget _layout(BuildContext context, Size size) {
    final pad = MediaQuery.paddingOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final width = min(size.width, 520.0);
    final textH = 188 * scale;
    final controlsH = 34 + 56 + 8 + 48 + max(pad.bottom, 10.0) + 4;
    final skyH = size.height - textH - controlsH;
    final rope = width * 0.91;
    final ropeY = pad.top + max(44.0, skyH * 0.2);

    return AnimatedBuilder(
      animation: _pages,
      builder: (context, child) {
        final page = _pages.hasClients && _pages.position.haveDimensions
            ? _pages.page!
            : _page.toDouble();
        final look = _look(page.clamp(0, _texts.length - 1));
        return ColoredBox(
          color: look.ground,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: skyH,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: SkyPainter(
                      look,
                      _sky,
                      ropeY: ropeY / skyH,
                      arcTop: 0.62,
                      rope: rope,
                    ),
                  ),
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                for (final (i, (title, text)) in _texts.indexed)
                  Center(
                    child: SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          Expanded(
                            child: ExcludeSemantics(
                              child: switch (i) {
                                0 => _MahyaArt(top: ropeY, width: rope),
                                1 => _ToolsArt(
                                  top: pad.top,
                                  active: _page == 1,
                                ),
                                _ => _NoticeArt(top: pad.top),
                              },
                            ),
                          ),
                          SizedBox(height: textH, child: _text(title, text)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _controls(width),
          SizedBox(height: max(pad.bottom, 10) + 4),
        ],
      ),
    );
  }

  Widget _text(String title, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(26, 14, 26, 0),
    child: Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: Mahya.display,
            fontSize: 28,
            height: 1.15,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: min(MediaQuery.sizeOf(context).width, 520) - 52,
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.42,
                  color: Color(0xFFD5DBF7),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _controls(double width) => SizedBox(
    width: width,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SizedBox(
            height: 34,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _texts.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 26 : 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: i == _page ? Mahya.bulb : const Color(0xFF46528F),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy
                  ? null
                  : () => _last ? _finish(notify: true) : _go(_page + 1),
              child: Text(
                _last ? 'Bildirimleri aç' : 'Devam',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFD5DBF7),
              ),
              onPressed: _busy
                  ? null
                  : () =>
                        _last ? _finish(notify: false) : _go(_texts.length - 1),
              child: Text(
                _last ? 'Şimdi değil' : 'Geç',
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Minareler arasında, ışıklarla yazılmış şu anki saat.
class _MahyaArt extends StatefulWidget {
  const _MahyaArt({required this.top, required this.width});

  final double top, width;

  @override
  State<_MahyaArt> createState() => _MahyaArtState();
}

class _MahyaArtState extends State<_MahyaArt> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(top: widget.top),
        child: SizedBox(
          width: widget.width,
          height: MahyaCountdown.heightFor(widget.width),
          child: MahyaCountdown(
            remaining: Duration(
              hours: now.hour,
              minutes: now.minute,
              seconds: now.second,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kendi kendine çekilen tesbihin ortasında kıbleyi bulan pusula.
class _ToolsArt extends StatefulWidget {
  const _ToolsArt({required this.top, required this.active});

  final double top;
  final bool active;

  @override
  State<_ToolsArt> createState() => _ToolsArtState();
}

class _ToolsArtState extends State<_ToolsArt> {
  static final _bearing = qiblaBearing(41.01, 28.95);
  Timer? _tick;
  int _count = 4;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tick ??= Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (widget.active && !reduceMotion(context)) {
        setState(() => _count = _count % 33 + 1);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(40, widget.top + 14, 40, 6),
    child: LayoutBuilder(
      builder: (context, box) {
        final w = min(box.maxWidth, box.maxHeight / 1.12);
        final h = min(box.maxHeight, w * 1.3);
        final dial = w * 0.62;
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              children: [
                Positioned.fill(child: Tesbih(count: _count, target: 33)),
                Positioned(
                  left: (w - dial) / 2,
                  top: (h - w * 0.27) * 0.46 - dial / 2,
                  width: dial,
                  height: dial,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 2600),
                    curve: Curves.easeOutBack,
                    builder: (context, v, _) => Compass(
                      heading: _bearing * v,
                      bearing: _bearing,
                      glow: ((v - 0.9) * 10).clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Sırayla düşen örnek bildirimler.
class _NoticeArt extends StatelessWidget {
  const _NoticeArt({required this.top});

  final double top;

  static const _items = [
    ('İftara 1 saat kaldı', 'Kilit ekranında canlı geri sayar'),
    ('İmsaka 45 dakika kaldı', 'Sahur biterken hatırlatır'),
    ('Günün hadisi', 'Kolaylaştırın, zorlaştırmayın.'),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(34, top + 20, 34, 40),
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 330,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 1500),
            builder: (context, v, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, (title, text)) in _items.indexed)
                  _card(
                    title,
                    text,
                    Curves.easeOutBack.transform(
                      ((v - 0.12 - i * 0.24) / 0.4).clamp(0.0, 1.0),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _card(String title, String text, double v) => Opacity(
    opacity: v.clamp(0.0, 1.0),
    child: Transform.translate(
      offset: Offset(0, -34 * (1 - v)),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.fromLTRB(12, 13, 16, 13),
        decoration: BoxDecoration(
          color: const Color(0xFF232E68),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF3D4A8C)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Mahya.night,
                shape: BoxShape.circle,
              ),
              child: CustomPaint(
                painter: CrescentPainter(const AlwaysStoppedAnimation(1)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFFCAD2F4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
