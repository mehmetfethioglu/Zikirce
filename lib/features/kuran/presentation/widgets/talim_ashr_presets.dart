/// Preset definition for well-known Ashr-i Sherif selections.
class AshrPreset {
  final String title;
  final String arabicTitle;
  final String subtitle;
  final int surahId;
  final int startAyah;
  final int endAyah;
  final String icon;
  final String benefit;

  const AshrPreset({
    required this.title,
    required this.arabicTitle,
    required this.subtitle,
    required this.surahId,
    required this.startAyah,
    required this.endAyah,
    required this.icon,
    required this.benefit,
  });
}

const List<AshrPreset> kFamousAshrPresets = [
  AshrPreset(
    title: 'Âmenerrasûlü',
    arabicTitle: 'آمَنَ الرَّسُولُ',
    subtitle: 'Bakara Sûresi (285-286. Âyetler)',
    surahId: 2,
    startAyah: 285,
    endAyah: 286,
    icon: '🛡️',
    benefit: 'Gece okuyana kâfidir, her türlü şerden muhafaza eder.',
  ),
  AshrPreset(
    title: 'Hüvallâhüllezi (Lev Enzelnâ)',
    arabicTitle: 'لَوْ أَنْزَلْنَا هَٰذَا الْقُرْآنَ',
    subtitle: 'Haşr Sûresi (21-24. Âyetler)',
    surahId: 59,
    startAyah: 21,
    endAyah: 24,
    icon: '✨',
    benefit: 'Sabah-akşam okuyana 70 bin melek akşama kadar istiğfar eder.',
  ),
  AshrPreset(
    title: 'Âyetü\'l-Kürsî',
    arabicTitle: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ',
    subtitle: 'Bakara Sûresi (255. Âyet)',
    surahId: 2,
    startAyah: 255,
    endAyah: 255,
    icon: '👑',
    benefit: 'Kur\'ân-ı Kerîm\'in en faziletli ve en yüce âyetidir.',
  ),
  AshrPreset(
    title: 'Fetih Sûresi Sonu',
    arabicTitle: 'مُحَمَّدٌ رَسُولُ اللَّهِ',
    subtitle: 'Fetih Sûresi (27-29. Âyetler)',
    surahId: 48,
    startAyah: 27,
    endAyah: 29,
    icon: '🏆',
    benefit: 'Manevi fetih, zafer ve Peygamber ﷺ sevgisi vesilesidir.',
  ),
  AshrPreset(
    title: 'Yâsîn-i Şerif Başı',
    arabicTitle: 'يس ¤ وَالْقُرْآنِ الْحَكِيمِ',
    subtitle: 'Yâsîn Sûresi (1-12. Âyetler)',
    surahId: 36,
    startAyah: 1,
    endAyah: 12,
    icon: '🌿',
    benefit: 'Kur\'ân\'ın kalbidir; hacetlerin kabulüne ve kalbe sürurdur.',
  ),
  AshrPreset(
    title: 'Mülk (Tebâreke) Başı',
    arabicTitle: 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ',
    subtitle: 'Mülk Sûresi (1-14. Âyetler)',
    surahId: 67,
    startAyah: 1,
    endAyah: 14,
    icon: '🌌',
    benefit: 'Kabir azabından muhafaza edici ve nurlu bir kalkandır.',
  ),
  AshrPreset(
    title: 'Rahmân Sûresi Başı',
    arabicTitle: 'الرَّحْمَٰنُ ¤ عَلَّمَ الْقُرْآنَ',
    subtitle: 'Rahmân Sûresi (1-27. Âyetler)',
    surahId: 55,
    startAyah: 1,
    endAyah: 27,
    icon: '💎',
    benefit: 'Kur\'ân\'ın zîneti; ilâhî nimetlerin tefekkürü ve şükrüdür.',
  ),
  AshrPreset(
    title: 'Vâkıa Sûresi Başı',
    arabicTitle: 'إِذَا وَقَعَتِ الْوَاقِعَةُ',
    subtitle: 'Vâkıa Sûresi (1-26. Âyetler)',
    surahId: 56,
    startAyah: 1,
    endAyah: 26,
    icon: '🌾',
    benefit: 'Manevi zenginlik, bereket ve rızık darlığından necattır.',
  ),
  AshrPreset(
    title: 'Nebe (Amme) Başı',
    arabicTitle: 'عَمَّ يَتَسَاءَلُونَ',
    subtitle: 'Nebe Sûresi (1-16. Âyetler)',
    surahId: 78,
    startAyah: 1,
    endAyah: 16,
    icon: '⚡',
    benefit: 'Ahiret tefekkürü ve hıfz taliminin en mühim temelidir.',
  ),
  AshrPreset(
    title: 'İnşirah Sûresi',
    arabicTitle: 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ',
    subtitle: 'İnşirah Sûresi (1-8. Âyetler)',
    surahId: 94,
    startAyah: 1,
    endAyah: 8,
    icon: '🤍',
    benefit: 'Gönül darlığını giderir, zorlukları suhuletle kolaylaştırır.',
  ),
];
