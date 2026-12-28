import 'dart:io';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/planner.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: _list(context),
        ),
      ),
    ),
  );

  Widget _list(BuildContext context) {
    final s = state.settings;
    void set(void Function(Settings) f) => state.updateSettings(f);

    Widget title(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
    Widget toggle(
      String text,
      bool value,
      void Function(Settings, bool) f, {
      String? note,
    }) => SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(text),
      subtitle: note == null ? null : Text(note),
      value: value,
      onChanged: (v) => set((s) => f(s, v)),
    );
    Widget minutes(int value, void Function(Settings, int) f) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Wrap(
        spacing: 8,
        children: [
          for (final m in const [15, 30, 45, 60])
            ChoiceChip(
              label: Text(m == 60 ? '1 saat' : '$m dk'),
              selected: value == m,
              showCheckmark: false,
              onSelected: (_) => set((s) => f(s, m)),
            ),
        ],
      ),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        if (!state.notificationsEnabled)
          _Notice(
            text: 'Bildirimler kapalı. İftar ve sahur hatırlatmaları gelmez.',
            action: 'Bildirimleri aç',
            onTap: () async {
              final ok =
                  await state.notifications?.requestPermission() ?? false;
              if (!ok) await state.notifications?.openSettings();
              await state.resume();
            },
          )
        else if (!state.exactAllowed)
          _Notice(
            text: 'Telefonunuz bildirimleri geciktirebilir. Tam vaktinde gelmeleri için alarm iznini açın.',
            action: 'İzni aç',
            onTap: () => state.notifications?.requestExact(),
          ),
        title('İftar ve sahur'),
        toggle(
          'İftar yaklaşırken',
          s.iftarSoon,
          (s, v) => s.iftarSoon = v,
          note: 'Kilit ekranında canlı geri sayar',
        ),
        if (s.iftarSoon)
          minutes(s.iftarSoonMinutes, (s, v) => s.iftarSoonMinutes = v),
        toggle('İftar vaktinde', s.iftarNow, (s, v) => s.iftarNow = v),
        toggle(
          'Sahur biterken',
          s.sahurSoon,
          (s, v) => s.sahurSoon = v,
          note: 'İmsaktan ${durationText(s.sahurSoonMinutes)} önce',
        ),
        if (s.sahurSoon)
          minutes(s.sahurSoonMinutes, (s, v) => s.sahurSoonMinutes = v),
        toggle(
          'Yalnızca Ramazan ayında',
          s.ramadanOnly,
          (s, v) => s.ramadanOnly = v,
          note: 'Nafile veya kaza orucu tutuyorsanız kapatın',
        ),
        title('Namaz vakitleri'),
        for (var i = 0; i < prayerNames.length; i++)
          toggle(prayerNames[i], s.prayers[i], (s, v) => s.prayers[i] = v),
        title('Ayet, hadis ve dua'),
        toggle(
          'Gün içinde gönder',
          s.daily,
          (s, v) => s.daily = v,
          note: 'Sabah 9 ile akşam 21.30 arasında, farklı saatlerde',
        ),
        if (s.daily)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final n in const [1, 3, 5])
                  ChoiceChip(
                    label: Text('Günde $n'),
                    selected: s.dailyCount == n,
                    showCheckmark: false,
                    onSelected: (_) => set((s) => s.dailyCount = n),
                  ),
              ],
            ),
          ),
        toggle(
          'Kandil ve bayramlar',
          s.religiousDays,
          (s, v) => s.religiousDays = v,
        ),
        title('Görünüm'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'system', label: Text('Telefon')),
              ButtonSegment(value: 'light', label: Text('Açık')),
              ButtonSegment(value: 'dark', label: Text('Koyu')),
            ],
            selected: {s.theme},
            onSelectionChanged: (v) => set((s) => s.theme = v.first),
          ),
        ),
        if (Platform.isAndroid)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: const Text('Ana ekrana widget ekle'),
            trailing: const Icon(Icons.add_to_home_screen),
            onTap: () => HomeWidget.requestPinWidget(
              androidName: 'PrayerWidgetProvider',
            ),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Text(
            'Vakitler ve ayet mealleri Diyanet İşleri Başkanlığı verilerinden alınır. Hava durumu: Open-Meteo.com. Bu uygulama Diyanet\'in resmî uygulaması değildir.',
          ),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.action,
    required this.onTap,
  });

  final String text, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      decoration: BoxDecoration(
        color: c.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: TextStyle(color: c.onSurface, height: 1.35)),
          TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
  }
}
