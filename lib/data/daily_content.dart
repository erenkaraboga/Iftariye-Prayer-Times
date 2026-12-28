/// Ayet mealleri: Diyanet İşleri (tr.diyanet). Hadis metinleri kısaltılmıştır;
/// numaralar kaynak eserdeki hadis numarasıdır.
enum ContentKind { ayet, hadis, dua, bilgi }

class DailyContent {
  const DailyContent(this.kind, this.text, this.source);

  final ContentKind kind;
  final String text, source;

  String get title => switch (kind) {
        ContentKind.ayet => 'Günün ayeti',
        ContentKind.hadis => 'Günün hadisi',
        ContentKind.dua => 'Günün duası',
        ContentKind.bilgi => 'Biliyor muydunuz?',
      };
}

DailyContent contentFor(List<DailyContent> all, DateTime day) {
  final n = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return all[n % all.length];
}

const dailyContent = [
  DailyContent(ContentKind.ayet, 'Artık Beni anın, Ben de sizi anayım; Bana şükredin, nankörlük etmeyin.', 'Bakara, 152'),
  DailyContent(ContentKind.hadis, 'Ameller niyetlere göredir. Herkes için niyet ettiğinin karşılığı vardır.', 'Buhârî, 1'),
  DailyContent(ContentKind.dua, 'Susuzluk gitti, damarlar nemlendi ve inşallah ecir hasıl oldu.', 'İftar duası · Ebû Dâvûd, 2357'),
  DailyContent(ContentKind.bilgi, 'Ramazan gecelerinde iki minare arasına asılan ışıklı yazılara mahya denir.', 'Kısa bilgi'),
  DailyContent(ContentKind.hadis, 'Sahur yapın; çünkü sahurda bereket vardır.', 'Buhârî, 1923'),
  DailyContent(ContentKind.ayet, 'Ey İnananlar! Sabır ve namazla yardım dileyin. Allah, muhakkak ki sabredenlerle beraberdir.', 'Bakara, 153'),
  DailyContent(ContentKind.hadis, 'Müslüman, dilinden ve elinden Müslümanların selamette kaldığı kimsedir.', 'Buhârî, 10'),
  DailyContent(ContentKind.ayet, 'Kullarım sana Beni sorarlarsa, bilsinler ki Ben, şüphesiz onlara yakınım. Benden isteyenin, dua ettiğinde duasını kabul ederim. Artık onlar da davetimi kabul edip Bana inansınlar ki doğru yolda yürüyenlerden olsunlar.', 'Bakara, 186'),
  DailyContent(ContentKind.hadis, 'İftar vakti girer girmez oruçlarını açtıkları sürece insanlar hayır üzerindedir.', 'Buhârî, 1957'),
  DailyContent(ContentKind.dua, 'Rabbimiz! Bize dünyada iyiyi, ahirette de iyiyi ver, bizi ateşin azabından koru.', 'Bakara, 201'),
  DailyContent(ContentKind.ayet, 'Size bir selam verildiği zaman, ondan daha iyisiyle selam verin veya ayniyle mukabele edin. Allah her şeyin hesabını gereği gibi yapandır.', 'Nisâ, 86'),
  DailyContent(ContentKind.hadis, 'Hiçbiriniz, kendisi için istediğini kardeşi için de istemedikçe iman etmiş olmaz.', 'Buhârî, 13'),
  DailyContent(ContentKind.bilgi, 'İmsak, sahurun bittiği ve orucun başladığı vakittir.', 'Kısa bilgi'),
  DailyContent(ContentKind.ayet, 'De ki: "Allah\'ın bize yazdığından başkası başımıza gelmez. O bizim Mevlamızdır, inananlar Allah\'a güvensin."', 'Tevbe, 51'),
  DailyContent(ContentKind.hadis, 'Kolaylaştırın, zorlaştırmayın. Müjdeleyin, nefret ettirmeyin.', 'Buhârî, 69'),
  DailyContent(ContentKind.hadis, 'Sizin en hayırlınız, Kur\'an\'ı öğrenen ve öğretendir.', 'Buhârî, 5027'),
  DailyContent(ContentKind.ayet, 'Onlar inanmışlar, kalpleri Allah\'ı anmakla huzura kavuşmuştur. Dikkat edin, kalpler ancak Allah\'ı anmakla huzura kavuşur.', 'Ra\'d, 28'),
  DailyContent(ContentKind.hadis, 'Allah\'a ve ahiret gününe iman eden kimse ya hayır söylesin yahut sussun.', 'Buhârî, 6018'),
  DailyContent(ContentKind.dua, 'Rabbimiz! Bizi doğru yola erdirdikten sonra kalplerimizi eğriltme, katından bize rahmet bağışla; şüphesiz Sen sonsuz bağışta bulunansın.', 'Âl-i İmrân, 8'),
  DailyContent(ContentKind.ayet, 'Allah şüphesiz adaleti, iyilik yapmayı, yakınlara bakmayı emreder; hayasızlığı, fenalığı ve haddi aşmayı yasak eder. Tutasınız diye size öğüt verir.', 'Nahl, 90'),
  DailyContent(ContentKind.hadis, 'Oruçlunun iki sevinç anı vardır: Biri iftar ettiğinde, diğeri Rabbine kavuştuğunda.', 'Buhârî, 1904'),
  DailyContent(ContentKind.bilgi, 'Teravih, Ramazan gecelerinde yatsı namazından sonra kılınan namazdır.', 'Kısa bilgi'),
  DailyContent(ContentKind.ayet, 'Kadın, erkek, inanmış olarak kim iyi iş işlerse, ona hoş bir hayat yaşatacağız. Ecirlerini yaptıklarından daha güzeli ile ödeyeceğiz.', 'Nahl, 97'),
  DailyContent(ContentKind.hadis, 'Allah sizin suretlerinize ve mallarınıza bakmaz; kalplerinize ve amellerinize bakar.', 'Müslim, 6543'),
  DailyContent(ContentKind.ayet, 'Rahman\'ın kulları yeryüzünde mütevazı yürürler. Bilgisizler kendilerine takıldıkları zaman onlara güzel ve yumuşak söz söylerler.', 'Furkân, 63'),
  DailyContent(ContentKind.hadis, 'Kim inanarak ve sevabını yalnızca Allah\'tan umarak Ramazan orucunu tutarsa geçmiş günahları bağışlanır.', 'Buhârî, 38'),
  DailyContent(ContentKind.dua, 'Rabbim! Beni ve çocuklarımı namaz kılanlardan eyle. Rabbimiz! Duamı kabul buyur.', 'İbrâhîm, 40'),
  DailyContent(ContentKind.hadis, 'Üstteki el, alttaki elden daha hayırlıdır. Üstteki veren, alttaki isteyen eldir.', 'Buhârî, 1429'),
  DailyContent(ContentKind.ayet, 'De ki: "Ey kendilerine kötülük edip aşırı giden kullarım! Allah\'ın rahmetinden umudunuzu kesmeyin. Doğrusu Allah günahların hepsini bağışlar. Çünkü O, bağışlayandır, merhametlidir."', 'Zümer, 53'),
  DailyContent(ContentKind.hadis, 'Allah\'a en sevimli amel, az da olsa devamlı yapılanıdır.', 'Buhârî, 6465'),
  DailyContent(ContentKind.ayet, 'Şüphesiz müminler birbiri ile kardeştirler; öyle ise dargın olan kardeşlerinizin arasını düzeltin; Allah\'tan sakının ki size acısın.', 'Hucurât, 10'),
  DailyContent(ContentKind.bilgi, 'Ramazan\'da hastalık veya yolculuk sebebiyle tutulamayan oruçlar, başka günlerde kaza edilir.', 'Bakara, 184'),
  DailyContent(ContentKind.hadis, 'Cennette Reyyan adında bir kapı vardır. Kıyamet gününde bu kapıdan yalnızca oruç tutanlar girecektir.', 'Buhârî, 1896'),
  DailyContent(ContentKind.ayet, 'Ey insanlar! Doğrusu Biz sizleri bir erkekle bir dişiden yarattık. Sizi milletler ve kabileler haline koyduk ki birbirinizi kolayca tanıyasınız. Şüphesiz, Allah katında en değerliniz, O\'na karşı gelmekten en çok sakınanızdır. Allah bilendir, haberdardır.', 'Hucurât, 13'),
  DailyContent(ContentKind.hadis, 'İki nimet vardır ki insanların çoğu bunların farkına varamaz: sağlık ve boş vakit.', 'Buhârî, 6412'),
  DailyContent(ContentKind.dua, 'Rabbimiz! Hesap görülecek günde, beni, anamı babamı ve inananları bağışla.', 'İbrâhîm, 41'),
  DailyContent(ContentKind.ayet, 'Andolsun ki insanı Biz yarattık; nefsinin kendisine fısıldadıklarını biliriz; Biz ona şah damarından daha yakınız.', 'Kâf, 16'),
  DailyContent(ContentKind.hadis, 'Allah, insanlara merhamet etmeyene merhamet etmez.', 'Buhârî, 7376'),
  DailyContent(ContentKind.hadis, 'İnsanlara teşekkür etmeyen Allah\'a da şükretmez.', 'Ebû Dâvûd, 4811'),
  DailyContent(ContentKind.ayet, 'Rabbin şüphesiz sana verecek ve sen de hoşnut olacaksın.', 'Duhâ, 5'),
  DailyContent(ContentKind.bilgi, 'Hicri takvim ayın hareketine göredir. Bu yüzden Ramazan her yıl yaklaşık 11 gün erken gelir.', 'Kısa bilgi'),
  DailyContent(ContentKind.hadis, 'Kim bir oruçluya iftar yemeği verirse, oruçlunun sevabından eksilmeksizin onun kadar sevap kazanır.', 'Tirmizî, 807'),
  DailyContent(ContentKind.ayet, 'Gerçekten, güçlükle beraber bir kolaylık vardır.', 'İnşirâh, 6'),
  DailyContent(ContentKind.dua, 'Rabbimiz! Bize eşlerimizden ve çocuklarımızdan gözümüzün aydınlığı olacak insanlar ihsan et ve bizi, Allah\'a karşı gelmekten sakınanlara önder yap.', 'Furkân, 74'),
  DailyContent(ContentKind.hadis, 'Her iyilik sadakadır. Kardeşini güler yüzle karşılaman da bir iyiliktir.', 'Tirmizî, 1970'),
  DailyContent(ContentKind.ayet, 'Kadir gecesi bin aydan hayırlıdır.', 'Kadr, 3'),
  DailyContent(ContentKind.hadis, 'Dua ibadetin ta kendisidir.', 'Ebû Dâvûd, 1479'),
  DailyContent(ContentKind.ayet, 'Kim zerre kadar iyilik yapmışsa onu görür.', 'Zilzâl, 7'),
  DailyContent(ContentKind.hadis, 'Kim Kadir gecesini inanarak ve sevabını yalnızca Allah\'tan umarak ihya ederse geçmiş günahları bağışlanır.', 'Buhârî, 35'),
];
