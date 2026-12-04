class PhilosopherQuote {
  final String text;
  final String author;

  const PhilosopherQuote({
    required this.text,
    required this.author,
  });

  String formatted() => '"$text" — $author';
}

/// Finansal disiplin, ölçülülük ve günlük alışkanlık üzerine
/// ünlü filozoflardan derlenmiş motive edici sözler (TR & EN).
class PhilosopherQuotes {
  static const List<PhilosopherQuote> _tr = [
    PhilosopherQuote(
      text: 'Zenginlik çok şeye sahip olmak değil, az şeye ihtiyaç duymaktır.',
      author: 'Epiktetos',
    ),
    PhilosopherQuote(
      text: 'Ne isek onu tekrar tekrar yaptığımız şeyler belirler. Mükemmellik bir eylem değil, bir alışkanlıktır.',
      author: 'Aristoteles',
    ),
    PhilosopherQuote(
      text: 'Yoksul olan az şeye sahip olan değil, daha fazlasını arzulayandır.',
      author: 'Seneca',
    ),
    PhilosopherQuote(
      text: 'Küçük harcamalara dikkat et; ufak bir delik koca bir gemiyi batırır.',
      author: 'Benjamin Franklin',
    ),
    PhilosopherQuote(
      text: 'Bin millik bir yolculuk tek bir adımla başlar.',
      author: 'Lao Tzu',
    ),
    PhilosopherQuote(
      text: 'Kendine hâkim olan insan, bir şehri fethedenden daha güçlüdür.',
      author: 'Marcus Aurelius',
    ),
    PhilosopherQuote(
      text: 'Azla yetinenin serveti hiç tükenmez.',
      author: 'Epikür',
    ),
    PhilosopherQuote(
      text: 'En büyük zenginlik, ölçülü yaşayabilmektir.',
      author: 'Platon',
    ),
    PhilosopherQuote(
      text: 'Ne kadar yavaş ilerlediğin önemli değil, yeter ki durma.',
      author: 'Konfüçyüs',
    ),
    PhilosopherQuote(
      text: 'Bilinçli harcanan her kuruş, geleceğe bırakılmış bir özgürlüktür.',
      author: 'Sokrates',
    ),
    PhilosopherQuote(
      text: 'Ölçü ve denge, insanın hem cebini hem ruhunu korur.',
      author: 'Farabi',
    ),
    PhilosopherQuote(
      text: 'Bugünün küçük disiplini, yarının büyük huzurunu kurar.',
      author: 'Marcus Aurelius',
    ),
    PhilosopherQuote(
      text: 'Özgür insan, arzularının efendisi olabilen insandır.',
      author: 'Epiktetos',
    ),
    PhilosopherQuote(
      text: 'Para iyi bir hizmetkâr ama kötü bir efendidir.',
      author: 'Seneca',
    ),
    PhilosopherQuote(
      text: 'İnsan, neye dikkatini verirse onu büyütür.',
      author: 'Mevlânâ',
    ),
    PhilosopherQuote(
      text: 'Kendi düzenini kuran kişi, fırtınalardan korkmaz.',
      author: 'Montaigne',
    ),
    PhilosopherQuote(
      text: 'Zenginlik deniz suyu gibidir; içtikçe susuzluğu artar, ancak ölçüyle anlam kazanır.',
      author: 'Arthur Schopenhauer',
    ),
    PhilosopherQuote(
      text: 'Güçlü bir yarın, bugünkü bilinçli tercihlerin toplamıdır.',
      author: 'İbn Sina',
    ),
    PhilosopherQuote(
      text: 'Her gün küçük bir adım atan, bir yıl sonra dağları aşar.',
      author: 'Konfüçyüs',
    ),
    PhilosopherQuote(
      text: 'Değişmeyen tek şey değişimdir; bütçeni yöneten geleceğini yönetir.',
      author: 'Herakleitos',
    ),
  ];

  static const List<PhilosopherQuote> _en = [
    PhilosopherQuote(
      text: 'Wealth consists not in having great possessions, but in having few wants.',
      author: 'Epictetus',
    ),
    PhilosopherQuote(
      text: 'We are what we repeatedly do. Excellence, then, is not an act, but a habit.',
      author: 'Aristotle',
    ),
    PhilosopherQuote(
      text: 'It is not the man who has too little, but the man who craves more, that is poor.',
      author: 'Seneca',
    ),
    PhilosopherQuote(
      text: 'Beware of little expenses; a small leak will sink a great ship.',
      author: 'Benjamin Franklin',
    ),
    PhilosopherQuote(
      text: 'A journey of a thousand miles begins with a single step.',
      author: 'Lao Tzu',
    ),
    PhilosopherQuote(
      text: 'You have power over your mind—not outside events. Realize this, and you will find strength.',
      author: 'Marcus Aurelius',
    ),
    PhilosopherQuote(
      text: 'Nothing is enough for the man to whom enough is too little.',
      author: 'Epicurus',
    ),
    PhilosopherQuote(
      text: 'The greatest wealth is to live content with little.',
      author: 'Plato',
    ),
    PhilosopherQuote(
      text: 'It does not matter how slowly you go as long as you do not stop.',
      author: 'Confucius',
    ),
    PhilosopherQuote(
      text: 'He who is not contented with what he has would not be contented with what he would like to have.',
      author: 'Socrates',
    ),
    PhilosopherQuote(
      text: 'Moderation and balance guard both the mind and the household.',
      author: 'Al-Farabi',
    ),
    PhilosopherQuote(
      text: 'Small daily discipline builds tomorrow\'s quiet freedom.',
      author: 'Marcus Aurelius',
    ),
    PhilosopherQuote(
      text: 'No man is free who is not master of himself.',
      author: 'Epictetus',
    ),
    PhilosopherQuote(
      text: 'Money is a good servant, but a dangerous master.',
      author: 'Seneca',
    ),
    PhilosopherQuote(
      text: 'What you give your attention to grows.',
      author: 'Rumi',
    ),
    PhilosopherQuote(
      text: 'Order in small daily matters brings calm in great storms.',
      author: 'Montaigne',
    ),
    PhilosopherQuote(
      text: 'Wealth is like sea-water; the more we drink, the thirstier we become—unless guided by measure.',
      author: 'Arthur Schopenhauer',
    ),
    PhilosopherQuote(
      text: 'A strong tomorrow is built from today\'s mindful choices.',
      author: 'Avicenna',
    ),
    PhilosopherQuote(
      text: 'The man who moves a mountain begins by carrying away small stones.',
      author: 'Confucius',
    ),
    PhilosopherQuote(
      text: 'Day by day, what you choose and what you track is who you become.',
      author: 'Heraclitus',
    ),
  ];

  static List<PhilosopherQuote> forLanguage(String lang) =>
      lang == 'en' ? _en : _tr;

  /// Belirli bir takvim günü için deterministik "Günün Filozof Sözü" döner.
  static PhilosopherQuote forDate(DateTime date, {String lang = 'tr'}) {
    final list = forLanguage(lang);
    final daySeed = date.year * 372 + date.month * 31 + date.day;
    return list[daySeed.abs() % list.length];
  }

  /// İndeks bazlı söz döner (kullanıcı söz değiştirdiğinde veya 7 günlük bildirim planlarken).
  static PhilosopherQuote byIndex(int index, {String lang = 'tr'}) {
    final list = forLanguage(lang);
    return list[index.abs() % list.length];
  }
}
