/// Ayet mealleri: Diyanet İşleri (tr.diyanet). Hadis metinleri kısaltılmıştır;
/// numaralar kaynak eserdeki hadis numarasıdır.
enum ContentKind { ayet, hadis, dua, bilgi }

class DailyContent {
  const DailyContent(this.kind, this.text, this.source);

  final ContentKind kind;
  final String text, source;

  String get title => switch (kind) {
    ContentKind.ayet => 'Bir ayet',
    ContentKind.hadis => 'Bir hadis',
    ContentKind.dua => 'Bir dua',
    ContentKind.bilgi => 'Biliyor muydunuz?',
  };
}

int _epochDay(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// Günde [perDay] içerikten [slot] numaralısı. Liste bitmeden tekrar etmez.
DailyContent contentFor(
  List<DailyContent> all,
  DateTime day,
  int slot,
  int perDay,
) => all[(_epochDay(day) * perDay + slot) % all.length];

/// İçeriklerin gün içindeki dakikaları: 09:00-21:30 arasına yayılır ve
/// her gün biraz kayar, böylece hep aynı saatte gelmez.
List<int> contentMinutes(DateTime day, int perDay) {
  const from = 9 * 60, to = 21 * 60 + 30;
  final step = (to - from) / perDay;
  return [
    for (var i = 0; i < perDay; i++)
      (from +
              step *
                  (i +
                      0.15 +
                      0.7 * ((_epochDay(day) * 37 + i * 53) % 100) / 100))
          .round(),
  ];
}

/// Şu ana kadar gelmiş son içerik; sabah erkense günün ilki.
DailyContent currentContent(
  List<DailyContent> all,
  DateTime day,
  int minute,
  int perDay,
) {
  final due = contentMinutes(day, perDay).where((m) => m <= minute).length;
  return contentFor(all, day, due == 0 ? 0 : due - 1, perDay);
}

const dailyContent = [
  DailyContent(
    ContentKind.ayet,
    'Artık Beni anın, Ben de sizi anayım; Bana şükredin, nankörlük etmeyin.',
    'Bakara, 152',
  ),
  DailyContent(
    ContentKind.hadis,
    'Ameller niyetlere göredir. Herkes için niyet ettiğinin karşılığı vardır.',
    'Buhârî, 1',
  ),
  DailyContent(
    ContentKind.dua,
    'Susuzluk gitti, damarlar nemlendi ve inşallah ecir hasıl oldu.',
    'İftar duası · Ebû Dâvûd, 2357',
  ),
  DailyContent(
    ContentKind.bilgi,
    'Ramazan gecelerinde iki minare arasına asılan ışıklı yazılara mahya denir.',
    'Kısa bilgi',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ey İnananlar! Sabır ve namazla yardım dileyin. Allah, muhakkak ki sabredenlerle beraberdir.',
    'Bakara, 153',
  ),
  DailyContent(
    ContentKind.hadis,
    'Sahur yapın; çünkü sahurda bereket vardır.',
    'Buhârî, 1923',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kullarım sana Beni sorarlarsa, bilsinler ki Ben, şüphesiz onlara yakınım. Benden isteyenin, dua ettiğinde duasını kabul ederim. Artık onlar da davetimi kabul edip Bana inansınlar ki doğru yolda yürüyenlerden olsunlar.',
    'Bakara, 186',
  ),
  DailyContent(
    ContentKind.ayet,
    'Size bir selam verildiği zaman, ondan daha iyisiyle selam verin veya ayniyle mukabele edin. Allah her şeyin hesabını gereği gibi yapandır.',
    'Nisâ, 86',
  ),
  DailyContent(
    ContentKind.hadis,
    'Müslüman, dilinden ve elinden Müslümanların selamette kaldığı kimsedir.',
    'Buhârî, 10',
  ),
  DailyContent(
    ContentKind.ayet,
    'De ki: "Allah\'ın bize yazdığından başkası başımıza gelmez. O bizim Mevlamızdır, inananlar Allah\'a güvensin."',
    'Tevbe, 51',
  ),
  DailyContent(
    ContentKind.hadis,
    'İftar vakti girer girmez oruçlarını açtıkları sürece insanlar hayır üzerindedir.',
    'Buhârî, 1957',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Bize dünyada iyiyi, ahirette de iyiyi ver, bizi ateşin azabından koru.',
    'Bakara, 201',
  ),
  DailyContent(
    ContentKind.ayet,
    'Onlar inanmışlar, kalpleri Allah\'ı anmakla huzura kavuşmuştur. Dikkat edin, kalpler ancak Allah\'ı anmakla huzura kavuşur.',
    'Ra\'d, 28',
  ),
  DailyContent(
    ContentKind.ayet,
    'Allah şüphesiz adaleti, iyilik yapmayı, yakınlara bakmayı emreder; hayasızlığı, fenalığı ve haddi aşmayı yasak eder. Tutasınız diye size öğüt verir.',
    'Nahl, 90',
  ),
  DailyContent(
    ContentKind.hadis,
    'Hiçbiriniz, kendisi için istediğini kardeşi için de istemedikçe iman etmiş olmaz.',
    'Buhârî, 13',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kadın, erkek, inanmış olarak kim iyi iş işlerse, ona hoş bir hayat yaşatacağız. Ecirlerini yaptıklarından daha güzeli ile ödeyeceğiz.',
    'Nahl, 97',
  ),
  DailyContent(
    ContentKind.hadis,
    'Kolaylaştırın, zorlaştırmayın. Müjdeleyin, nefret ettirmeyin.',
    'Buhârî, 69',
  ),
  DailyContent(
    ContentKind.ayet,
    'Rahman\'ın kulları yeryüzünde mütevazı yürürler. Bilgisizler kendilerine takıldıkları zaman onlara güzel ve yumuşak söz söylerler.',
    'Furkân, 63',
  ),
  DailyContent(
    ContentKind.ayet,
    'De ki: "Ey kendilerine kötülük edip aşırı giden kullarım! Allah\'ın rahmetinden umudunuzu kesmeyin. Doğrusu Allah günahların hepsini bağışlar. Çünkü O, bağışlayandır, merhametlidir."',
    'Zümer, 53',
  ),
  DailyContent(
    ContentKind.hadis,
    'Sizin en hayırlınız, Kur\'an\'ı öğrenen ve öğretendir.',
    'Buhârî, 5027',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Bizi doğru yola erdirdikten sonra kalplerimizi eğriltme, katından bize rahmet bağışla; şüphesiz Sen sonsuz bağışta bulunansın.',
    'Âl-i İmrân, 8',
  ),
  DailyContent(
    ContentKind.ayet,
    'Şüphesiz müminler birbiri ile kardeştirler; öyle ise dargın olan kardeşlerinizin arasını düzeltin; Allah\'tan sakının ki size acısın.',
    'Hucurât, 10',
  ),
  DailyContent(
    ContentKind.bilgi,
    'İmsak, sahurun bittiği ve orucun başladığı vakittir.',
    'Kısa bilgi',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ey insanlar! Doğrusu Biz sizleri bir erkekle bir dişiden yarattık. Sizi milletler ve kabileler haline koyduk ki birbirinizi kolayca tanıyasınız. Şüphesiz, Allah katında en değerliniz, O\'na karşı gelmekten en çok sakınanızdır. Allah bilendir, haberdardır.',
    'Hucurât, 13',
  ),
  DailyContent(
    ContentKind.hadis,
    'Allah\'a ve ahiret gününe iman eden kimse ya hayır söylesin yahut sussun.',
    'Buhârî, 6018',
  ),
  DailyContent(
    ContentKind.ayet,
    'Andolsun ki insanı Biz yarattık; nefsinin kendisine fısıldadıklarını biliriz; Biz ona şah damarından daha yakınız.',
    'Kâf, 16',
  ),
  DailyContent(
    ContentKind.hadis,
    'Oruçlunun iki sevinç anı vardır: Biri iftar ettiğinde, diğeri Rabbine kavuştuğunda.',
    'Buhârî, 1904',
  ),
  DailyContent(
    ContentKind.ayet,
    'Rabbin şüphesiz sana verecek ve sen de hoşnut olacaksın.',
    'Duhâ, 5',
  ),
  DailyContent(
    ContentKind.ayet,
    'Gerçekten, güçlükle beraber bir kolaylık vardır.',
    'İnşirâh, 6',
  ),
  DailyContent(
    ContentKind.hadis,
    'Allah sizin suretlerinize ve mallarınıza bakmaz; kalplerinize ve amellerinize bakar.',
    'Müslim, 6543',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbim! Beni ve çocuklarımı namaz kılanlardan eyle. Rabbimiz! Duamı kabul buyur.',
    'İbrâhîm, 40',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kadir gecesi bin aydan hayırlıdır.',
    'Kadr, 3',
  ),
  DailyContent(
    ContentKind.hadis,
    'Kim inanarak ve sevabını yalnızca Allah\'tan umarak Ramazan orucunu tutarsa geçmiş günahları bağışlanır.',
    'Buhârî, 38',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kim zerre kadar iyilik yapmışsa onu görür.',
    'Zilzâl, 7',
  ),
  DailyContent(
    ContentKind.ayet,
    'Namazı kılın, zekatı verin, kendiniz için önden gönderdiğiniz her hayrı Allah katında bulacaksınız. Allah yaptıklarınızı şüphesiz görür.',
    'Bakara, 110',
  ),
  DailyContent(
    ContentKind.hadis,
    'Üstteki el, alttaki elden daha hayırlıdır. Üstteki veren, alttaki isteyen eldir.',
    'Buhârî, 1429',
  ),
  DailyContent(
    ContentKind.ayet,
    'Allah yolunda sarf edin, kendinizi kendi elinizle tehlikeye atmayın, işlerinizi iyi yapın. Şüphesiz Allah iyi iş yapanları sever.',
    'Bakara, 195',
  ),
  DailyContent(
    ContentKind.hadis,
    'Allah\'a en sevimli amel, az da olsa devamlı yapılanıdır.',
    'Buhârî, 6465',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Hesap görülecek günde, beni, anamı babamı ve inananları bağışla.',
    'İbrâhîm, 41',
  ),
  DailyContent(
    ContentKind.ayet,
    'Mallarını Allah yolunda sarfedenlerin durumu, her başağında yüz tane olmak üzere yedi başak veren tanenin durumu gibidir. Allah dilediğine kat kat verir. Allah\'ın lütfü geniştir, O her şeyi bilendir.',
    'Bakara, 261',
  ),
  DailyContent(
    ContentKind.ayet,
    'Güzel bir söz ve bağışlama, peşinden eza gelen bir sadakadan daha iyidir. Allah müstağnidir, Halim\'dir.',
    'Bakara, 263',
  ),
  DailyContent(
    ContentKind.hadis,
    'Cennette Reyyan adında bir kapı vardır. Kıyamet gününde bu kapıdan yalnızca oruç tutanlar girecektir.',
    'Buhârî, 1896',
  ),
  DailyContent(
    ContentKind.bilgi,
    'Teravih, Ramazan gecelerinde yatsı namazından sonra kılınan namazdır.',
    'Kısa bilgi',
  ),
  DailyContent(
    ContentKind.ayet,
    'Hikmeti dilediğine verir. Kime hikmet verilmişse şüphesiz ona çokça hayır verilmiştir. Bundan ancak akıl sahipleri ibret alır.',
    'Bakara, 269',
  ),
  DailyContent(
    ContentKind.ayet,
    'Sevdiğiniz şeylerden sarfetmedikçe iyiliğe erişemezsiniz. Her ne sarfederseniz, şüphesiz Allah onu bilir.',
    'Âl-i İmrân, 92',
  ),
  DailyContent(
    ContentKind.hadis,
    'İki nimet vardır ki insanların çoğu bunların farkına varamaz: sağlık ve boş vakit.',
    'Buhârî, 6412',
  ),
  DailyContent(
    ContentKind.ayet,
    'Onlar bollukta ve darlıkta sarfederler, öfkelerini yenerler, insanların kusurlarını affederler. Allah iyilik yapanları sever.',
    'Âl-i İmrân, 134',
  ),
  DailyContent(
    ContentKind.hadis,
    'Allah, insanlara merhamet etmeyene merhamet etmez.',
    'Buhârî, 7376',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Bize eşlerimizden ve çocuklarımızdan gözümüzün aydınlığı olacak insanlar ihsan et ve bizi, Allah\'a karşı gelmekten sakınanlara önder yap.',
    'Furkân, 74',
  ),
  DailyContent(
    ContentKind.ayet,
    'Allah\'a kulluk edin, O\'na bir şeyi ortak koşmayın. Ana babaya, yakınlara, yetimlere, düşkünlere, yakın komşuya, uzak komşuya, yanınızdaki arkadaşa, yolcuya ve elinizin altında bulunan kimselere iyilik edin. Allah, kendini beğenip öğünenleri elbette sevmez.',
    'Nisâ, 36',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kim ortaya bir iyilik koyarsa ona on katı verilir; ortaya bir kötülük koyan ise ancak misliyle cezalandırılır; onlara haksızlık yapılmaz.',
    'En\'âm, 160',
  ),
  DailyContent(
    ContentKind.hadis,
    'İnsanlara teşekkür etmeyen Allah\'a da şükretmez.',
    'Ebû Dâvûd, 4811',
  ),
  DailyContent(
    ContentKind.ayet,
    'Sen af yolunu tut, bağışla, uygun olanı emret, bilgisizlere aldırış etme.',
    'A\'râf, 199',
  ),
  DailyContent(
    ContentKind.hadis,
    'Kim bir oruçluya iftar yemeği verirse, oruçlunun sevabından eksilmeksizin onun kadar sevap kazanır.',
    'Tirmizî, 807',
  ),
  DailyContent(
    ContentKind.ayet,
    'İyi bilin ki, Allah\'ın dostlarına korku yoktur, onlar üzülmeyeceklerdir.',
    'Yûnus, 62',
  ),
  DailyContent(
    ContentKind.ayet,
    'Sabret, Allah iyi davrananların ecrini elbette zayi etmez.',
    'Hûd, 115',
  ),
  DailyContent(
    ContentKind.hadis,
    'Her iyilik sadakadır. Kardeşini güler yüzle karşılaman da bir iyiliktir.',
    'Tirmizî, 1970',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Kendimize yazık ettik; bizi bağışlamaz ve bize merhamet etmezsen biz kaybedenlerden oluruz.',
    'A\'râf, 23',
  ),
  DailyContent(
    ContentKind.ayet,
    'Allah\'ın verdiği nimetleri sayacak olsanız bitiremezsiniz; doğrusu Allah bağışlar, merhamet eder.',
    'Nahl, 18',
  ),
  DailyContent(
    ContentKind.hadis,
    'Dua ibadetin ta kendisidir.',
    'Ebû Dâvûd, 1479',
  ),
  DailyContent(
    ContentKind.ayet,
    'Sizde olanlar tükenir ama, Allah katında olanlar sonsuzdur, tükenmez. Sabredenlere ecirlerini, yaptıklarından daha güzeli ile ödeyeceğiz.',
    'Nahl, 96',
  ),
  DailyContent(
    ContentKind.ayet,
    'Allah şüphesiz sakınanlarla ve iyilik yapanlarla beraberdir.',
    'Nahl, 128',
  ),
  DailyContent(
    ContentKind.bilgi,
    'Ramazan\'da hastalık veya yolculuk sebebiyle tutulamayan oruçlar, başka günlerde kaza edilir.',
    'Bakara, 184',
  ),
  DailyContent(
    ContentKind.hadis,
    'Kim Kadir gecesini inanarak ve sevabını yalnızca Allah\'tan umarak ihya ederse geçmiş günahları bağışlanır.',
    'Buhârî, 35',
  ),
  DailyContent(
    ContentKind.ayet,
    'Bilmediğin şeyin ardına düşme; doğrusu kulak, göz ve kalp, bunların hepsi o şeyden sorumlu olur.',
    'İsrâ, 36',
  ),
  DailyContent(
    ContentKind.ayet,
    'Yeryüzünde böbürlenerek yürüme, çünkü sen ne yeri delebilir ve ne de boyca dağlara ulaşabilirsin.',
    'İsrâ, 37',
  ),
  DailyContent(
    ContentKind.hadis,
    'Aç olana yemek yediriniz, hastayı ziyaret ediniz.',
    'Buhârî, 5649',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbim! Bağışla, merhamet et, Sen merhamet edenlerin en hayırlısısın.',
    'Mü\'minûn, 118',
  ),
  DailyContent(
    ContentKind.ayet,
    'İnanan kullarıma söyle, en güzel şekilde konuşsunlar. Doğrusu şeytan aralarını bozmak ister. Şeytan şüphesiz insanın apaçık düşmanıdır.',
    'İsrâ, 53',
  ),
  DailyContent(
    ContentKind.hadis,
    'Yarım hurmayla bile olsa cehennemden korunun.',
    'Buhârî, 1417',
  ),
  DailyContent(
    ContentKind.ayet,
    'Kitap\'tan sana vahyolunanı oku; namaz kıl; muhakkak ki namaz hayasızlıktan ve fenalıktan alıkor; Allah\'ı anmak en büyük şeydir! Allah Yaptıklarınızı bilir.',
    'Ankebût, 45',
  ),
  DailyContent(
    ContentKind.ayet,
    'İçinizden, kendileriyle huzura kavuşacağınız eşler yaratıp; aranızda muhabbet ve rahmet var etmesi, O\'nun varlığının belgelerindendir. Bunlarda, düşünen millet için dersler vardır.',
    'Rûm, 21',
  ),
  DailyContent(
    ContentKind.hadis,
    'Güzel söz sadakadır, yol göstermek sadakadır.',
    'Buhârî, 2891',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ey inananlar! Allah\'ı çok anın.',
    'Ahzâb, 41',
  ),
  DailyContent(
    ContentKind.hadis,
    'Bir Müslüman ağaç diker de ondan bir insan yahut bir canlı yerse, bu onun için sadaka olur.',
    'Buhârî, 6012',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Bizi ve bizden önce inanmış olan kardeşlerimizi bağışla; kalbimizde müminlere karşı kin bırakma; Rabbimiz! Şüphesiz Sen şefkatlisin, merhametlisin.',
    'Haşr, 10',
  ),
  DailyContent(
    ContentKind.ayet,
    'İyilik ve fenalık bir değildir. Ey inanan kişi: Sen, fenalığı en güzel şekilde sav; o zaman, seninle arasında düşmanlık bulunan kişinin yakın bir dost gibi olduğunu görürsün.',
    'Fussilet, 34',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ama sabredip bağışlayanın işi, işte bu, azmedilmeye değer işlerdendir.',
    'Şûrâ, 43',
  ),
  DailyContent(
    ContentKind.hadis,
    'Ahlakı en güzel olanlarınız, sizin en hayırlılarınızdandır.',
    'Buhârî, 3559',
  ),
  DailyContent(ContentKind.ayet, 'İnsan ancak çalıştığına erişir.', 'Necm, 39'),
  DailyContent(
    ContentKind.hadis,
    'Münafığın alameti üçtür: Konuşursa yalan söyler, söz verirse sözünde durmaz, emanet edilene hainlik eder.',
    'Buhârî, 6095',
  ),
  DailyContent(
    ContentKind.ayet,
    'İyiliğin karşılığı ancak iyilik değil midir?',
    'Rahmân, 60',
  ),
  DailyContent(
    ContentKind.bilgi,
    'Hicri takvim ayın hareketine göredir. Bu yüzden Ramazan her yıl yaklaşık 11 gün erken gelir.',
    'Kısa bilgi',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ey inananlar! Allah\'tan sakının; herkes yarına ne hazırladığına baksın; Allah\'tan sakının, çünkü Allah işlediklerinizden haberdardır.',
    'Haşr, 18',
  ),
  DailyContent(
    ContentKind.hadis,
    'Mazlumun bedduasından sakın; çünkü onun duası ile Allah arasında perde yoktur.',
    'Buhârî, 2448',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbim! Bana ve ana babama verdiğin nimete şükürde, hoşnut olacağın işi yapmakta beni muvaffak kıl. Rahmetinle, beni iyi kullarının arasına koy.',
    'Neml, 19',
  ),
  DailyContent(
    ContentKind.ayet,
    'Başa gelen hiçbir musibet Allah\'ın izni olmaksızın olamaz; Allah\'a kim inanırsa onun gönlünü doğruya yöneltir. Allah herşeyi bilendir.',
    'Tegâbün, 11',
  ),
  DailyContent(
    ContentKind.ayet,
    'Varlıklı olan kimse, nafakayı varlığına göre versin; rızkı ancak kendisine yetecek kadar verilmiş olan kimse, Allah\'ın kendisine verdiğinden versin; Allah kimseye, verdiği rızkı aşan bir yük yüklemez. Allah, güçlükten sonra kolaylık verir.',
    'Talâk, 7',
  ),
  DailyContent(ContentKind.hadis, 'Haya, imanın bir şubesidir.', 'Buhârî, 9'),
  DailyContent(
    ContentKind.ayet,
    'Hanginizin daha iyi iş işlediğini belirtmek için, ölümü ve dirimi (hayatı) yaratan O\'dur. O, güçlüdür, bağışlayandır.',
    'Mülk, 2',
  ),
  DailyContent(
    ContentKind.hadis,
    'Sadaka hiçbir malı eksiltmez. Kim Allah için tevazu gösterirse Allah onu yükseltir.',
    'Müslim, 6592',
  ),
  DailyContent(
    ContentKind.ayet,
    'Arınmış olan, Rabbinin adını anıp namaz kılan, saadete erişecektir.',
    'A\'lâ, 14',
  ),
  DailyContent(ContentKind.ayet, 'Kendini arıtan saadete ermiştir.', 'Şems, 9'),
  DailyContent(
    ContentKind.hadis,
    'Kulun Rabbine en yakın olduğu hal secde halidir. Secdede duayı çok edin.',
    'Müslim, 1083',
  ),
  DailyContent(
    ContentKind.dua,
    'Rabbimiz! Katından bize rahmet ver ve işimizde doğruyu göster, bizi başarılı kıl.',
    'Kehf, 10',
  ),
  DailyContent(ContentKind.ayet, 'Yaratan Rabbinin adıyla oku!', 'Alak, 1'),
  DailyContent(
    ContentKind.hadis,
    'Siz yeryüzündekilere acıyın ki göktekiler de size acısın.',
    'Tirmizî, 1924',
  ),
  DailyContent(
    ContentKind.ayet,
    'Biz seni ancak alemlere rahmet olarak gönderdik.',
    'Enbiyâ, 107',
  ),
  DailyContent(
    ContentKind.ayet,
    'Ey inananlar! Sizi, mallarınız ve çocuklarınız Allah\'ı anmaktan alıkoymasın; böyle olanlar hüsrana uğrayanlardır.',
    'Münâfikûn, 9',
  ),
  DailyContent(
    ContentKind.hadis,
    'Müminlerin iman bakımından en olgunu, ahlakı en güzel olanıdır.',
    'Tirmizî, 1162',
  ),
  DailyContent(ContentKind.ayet, 'De ki: O Allah bir tektir.', 'İhlâs, 1'),
];
