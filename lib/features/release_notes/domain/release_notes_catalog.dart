import 'package:flutter/material.dart';

const String kCurrentAppVersion = '4.5.0';
const int kCurrentBuildNumber = 14;

@immutable
class ReleaseNoteHighlight {
  const ReleaseNoteHighlight({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;
}

@immutable
class ReleaseNoteEntry {
  const ReleaseNoteEntry({
    required this.version,
    required this.dateLabel,
    required this.headline,
    required this.highlights,
  });

  final String version;
  final String dateLabel;
  final String headline;
  final List<ReleaseNoteHighlight> highlights;
}

class ReleaseNotesCatalog {
  const ReleaseNotesCatalog._();

  static ReleaseNoteEntry get latest => entries.first;

  static const List<ReleaseNoteEntry> entries = [
    ReleaseNoteEntry(
      version: '4.5.0',
      dateLabel: 'Aralık 2026',
      headline: 'Yenilenen 2.5B Kıvrımlı Dünya & Rehber Turu',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.map_rounded,
          title: 'Dikey 2.5B Kıvrımlı Harita',
          detail:
              'Balıklıgöl, Harran kümbetleri, Göbeklitepe ve Ulu Cami ekranın tamamına kıvrımlı taş yollarla yayıldı.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.waving_hand_rounded,
          title: 'Etkileşimli Karşılama Turu',
          detail:
              'Yeni başlayanlar ve tekrar izlemek isteyenler için 3 adımlı görsel rehber eklendi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.new_releases_rounded,
          title: 'Uygulama İçi Sürüm Notları',
          detail:
              'Her güncellemede yenilikleri tek dokunuşla keşfedebilir, Ayarlar bölümünden geçmişe bakabilirsiniz.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.grid_view_rounded,
          title: 'Kusursuz Kelime Matrisi',
          detail:
              'Dar telefon ekranlarında sağ kenar taşma sorunu giderildi ve alt kelime tepsisi sadeleştirildi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.4.0',
      dateLabel: 'Kasım 2026',
      headline: '2.5B Şanlıurfa-Harran Vadisi & 25 Dönüm Noktası',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.explore_rounded,
          title: 'Gezgin Halil & Taş Yol Ağı',
          detail:
              'Dokunulan her medreseye taş yollardan yürüyen Halil ve yakınlaşan dinamik kamera.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.leaderboard_rounded,
          title: 'Divan Ligi & Gerçek Podyum',
          detail:
              'Profil sekmesinde 5 kademeli Divan Ligi ve gerçek zamanlı 3’lü podyum sıralaması.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.3.0',
      dateLabel: 'Ekim 2026',
      headline: 'Cühela Plus, Profil Fotoğrafı & Varsayılan Açık Tema',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.palette_rounded,
          title: 'Aydınlık Parşömen Tasarımı',
          detail:
              'Varsayılan açık tema, özelleştirilebilir oyuncu avatarı ve yeni madalyalar.',
        ),
      ],
    ),
  ];
}
