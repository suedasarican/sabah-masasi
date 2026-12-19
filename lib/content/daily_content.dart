import 'dart:math';

import '../core/date_utils.dart';

/// Odaklanma aşamasında sorulan "günün sorusu" havuzu.
const dailyQuestions = <String>[
  'Bugünü güzel kılacak tek şey ne olurdu?',
  'Bugün kendine hangi küçük iyiliği yapacaksın?',
  'Dün seni gülümseten bir an neydi?',
  'Bugün neyi bırakmaya hazırsın?',
  'Bugün kimi mutlu edebilirsin?',
  'Şu an minnettar olduğun üç şey ne?',
  'Bugün öğrenmek istediğin bir şey var mı?',
  'Bu hafta seni en çok ne heyecanlandırıyor?',
  'Bugün hangi işi ertelemeden bitirmek istersin?',
  'Kendini en çok ne zaman huzurlu hissediyorsun?',
  'Bugün telefondan uzak geçireceğin bir saati nasıl değerlendirirsin?',
  'Son okuduğun kitaptan aklında kalan bir cümle var mı?',
  'Bugün hangi duyguyla uyandın?',
  'Bugünün sonunda kendine ne söylemek istersin?',
  'Bugün bir arkadaşına ne yazmak isterdin?',
  'Seni zorlayan bir şeye bugün nasıl farklı bakabilirsin?',
  'Bugün hangi alışkanlığını bir adım ileri taşıyacaksın?',
  'Çocukken sabahları en çok neyi severdin?',
  'Bugün yürüyüşe çıksan nereye giderdin?',
  'Bugün hangi küçük başarıyı kutlamak istersin?',
  'Şu an zihnini en çok ne meşgul ediyor?',
  'Bugün hangi soruya cevap arıyorsun?',
  'Bugün daha yavaş yapmak istediğin bir şey ne?',
  'Bugün kendine hangi sözü veriyorsun?',
  'Bir yıl sonraki sen, bugünkü sana ne tavsiye ederdi?',
  'Bugün hangi rengi giymek ya da görmek istersin?',
  'Bugün kime teşekkür etmek istersin?',
  'Bugünün en önemli toplantısı ya da dersi hangisi, neye hazırlanmalısın?',
  'Bugün merak ettiğin bir konuyu 10 dakika araştırsan ne olurdu?',
  'Bugün neye "hayır" diyeceksin?',
];

/// Kelime avı temaları.
const wordThemes = <String, List<String>>{
  'Kahvaltı sofrası': [
    'simit',
    'peynir',
    'zeytin',
    'reçel',
    'bal',
    'çay',
    'kahve',
    'yumurta',
    'domates',
    'tereyağı',
  ],
  'Kitaplık': [
    'roman',
    'şiir',
    'yazar',
    'sayfa',
    'cilt',
    'öykü',
    'kahraman',
    'masal',
    'dergi',
    'kalem',
  ],
  'Doğa yürüyüşü': [
    'orman',
    'nehir',
    'çınar',
    'yaprak',
    'kuş',
    'bulut',
    'güneş',
    'tepe',
    'çiçek',
    'göl',
  ],
  'Duygular': [
    'huzur',
    'sevgi',
    'umut',
    'neşe',
    'merak',
    'şefkat',
    'cesaret',
    'özlem',
    'sabır',
    'heyecan',
  ],
  'Mevsimler': [
    'bahar',
    'yaz',
    'sonbahar',
    'kış',
    'yağmur',
    'kar',
    'rüzgar',
    'serin',
    'ılık',
    'güz',
  ],
  'Mutfak': [
    'tencere',
    'tava',
    'kaşık',
    'çatal',
    'bıçak',
    'fincan',
    'demlik',
    'tabak',
    'bardak',
    'fırın',
  ],
  'İstanbul': [
    'boğaz',
    'vapur',
    'martı',
    'galata',
    'kadıköy',
    'eminönü',
    'köprü',
    'simitçi',
    'tramvay',
    'sahil',
  ],
  'Müzik': [
    'nota',
    'ritim',
    'gitar',
    'piyano',
    'şarkı',
    'ezgi',
    'davul',
    'keman',
    'koro',
    'ses',
  ],
};

/// Soğuma aşaması için yazma ipuçları.
const writingPrompts = <String>[
  'Aklından geçenleri yargılamadan yaz.',
  'Bu sabah fark ettiğin küçük bir detayı anlat.',
  'Bugün nasıl hissetmek istiyorsun?',
  'Kafandaki en gürültülü düşünceyi kâğıda bırak.',
  'Şu an bulunduğun odayı beş duyunla anlat.',
  'Dün geceki rüyanı hatırlıyor musun?',
  'Bugünün sonunda neyle gurur duymak istersin?',
];

/// Gün için tekrarlanabilir seçimler: aynı gün herkes aynı soruyu görür.
class DailyContent {
  DailyContent(this.date) : _random = Random(daySeed(date));

  final DateTime date;
  final Random _random;

  late final String question =
      dailyQuestions[daySeed(date) % dailyQuestions.length];

  late final String writingPrompt =
      writingPrompts[(daySeed(date) ~/ 7) % writingPrompts.length];

  late final MapEntry<String, List<String>> wordTheme = () {
    final keys = wordThemes.keys.toList();
    final key = keys[_random.nextInt(keys.length)];
    return MapEntry(key, wordThemes[key]!);
  }();
}
