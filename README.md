# İftariye

İftar, sahur ve namaz vakitleri. Flutter ile yazılmıştır.
[Google Play](https://play.google.com/store/apps/details?id=com.erenkaraboga.prayer7)

## Özellikler

- Mahya ışıklarıyla geri sayım; günün vaktine ve hava durumuna göre değişen gökyüzü
- Aylık imsakiye, Ramazan tablosu ve dini günler takvimi
- İftar, sahur, namaz vakti ve günün içeriği bildirimleri (sunucusuz)
- Kıble yönü, zikirmatik, oruç ve kaza takibi
- Android ana ekran widget'ı
- İnternetsiz kullanım: yaklaşık bir aylık vakit telefonda saklanır

## Çalıştırma

```
flutter pub get
flutter run
flutter test
```

Play Store paketi için `android/key.properties` dosyasını doldurup
`flutter build appbundle` çalıştırın.

## Veri kaynakları

| Veri | Kaynak |
|---|---|
| Vakitler | ezanvakti.emushaf.net (Diyanet) |
| Yedek vakitler | api.aladhan.com, Diyanet yöntemi (13) |
| Hava durumu | open-meteo.com |
| Dini günler | Diyanet 2027 tablosu, `lib/data/religious_days.dart` |
| İçerikler | `lib/data/daily_content.dart` |

**Her yıl:** Diyanet yeni takvimi yayımlayınca `religious_days.dart` içindeki
`religiousDays` ve `ramadans` listelerini genişletin.

Uygulama simgeleri `python3 tool/make_icons.py` ile üretilir.

## Kod

- `lib/data`: kaynaklar ve sabit içerik
- `lib/services`: bildirim planı, konum, kıble
- `lib/ui`: ekranlar ve "Mahya" tasarım dili (`theme.dart`, `sky.dart`, `mahya_text.dart`, `crescent.dart`)
- `lib/app_state.dart`: uygulama durumu ve saklama
