import 'package:flutter/material.dart';

const String kCurrentAppVersion = '4.9.5';
const int kCurrentBuildNumber = 25;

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
      version: '4.9.5',
      dateLabel: 'Aralık 2026',
      headline:
          'Gerçekçi 3B Koşu Animasyonları, Yeni Arena Ligleri & Anlık Sıralama Bildirimleri',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.directions_run_rounded,
          title: 'Gerçekçi 3B Koşu & Yırtıcı Animasyonları',
          detail:
              'Halil’in boyu, zıplama yüksekliği ve koşu/kol salınımı yenilendi; kurt, aslan ve kaplan dörtnal animasyonları ile virajlı taş zemin dokusu pürüzsüzleştirildi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.notifications_active_rounded,
          title: 'Anlık İlk 3 Sıralama Bildirimleri',
          detail:
              'Haftalık İlk 3’te biri seni geçtiğinde Android ve iOS’ta anlık bildirim gelir; Ayarlar’dan tek dokunuşla açıp kapatabilirsin.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.emoji_events_rounded,
          title: 'Yeni Arena Ligleri & Oyun Dili',
          detail:
              'Haftalık ligler Acemi, Kâşif, Usta, Şampiyon ve Efsane kademeleriyle yenilendi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.9.4',
      dateLabel: 'Aralık 2026',
      headline:
          'Doğrulanmış Android Derin Bağlantılar & 18.544 Sesli Kelime Paketi',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.link_rounded,
          title: 'Doğrulanmış Derin Bağlantılar (App Links)',
          detail:
              'Meydan okuma (/c/) ve canlı düello (/d/) web bağlantıları Play App Signing SHA-256 doğrulamasıyla doğrudan uygulamayı açacak şekilde güncellendi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.record_voice_over_rounded,
          title: '18.544 Doğal Sesli Kelime & Baş Harf İpucu',
          detail:
              'Külliyat sıklık sırasına göre 18.544 kelime sesi ve oturumlarda anlamdan hemen sonra baş harf seslendirmesi aktif edildi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.wb_sunny_rounded,
          title: 'Fırınlanmış Medrese Işıkları',
          detail:
              'Medrese Kütüphanesi ve Taçkapı sahneleri Cycles ışık haritalarıyla derinleştirildi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.9.3',
      dateLabel: 'Aralık 2026',
      headline:
          '18.544 Doğal Sesli Kelime, Baş Harf Ses İpucu & Fırınlanmış Medrese Işıkları',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.record_voice_over_rounded,
          title: '18.544 Doğal Sesli Kelime',
          detail:
              'ElevenLabs v4 Türkçe anlatıcı arşivi külliyat sıklık sırasına göre 18.544 kelime ve anlamına genişletildi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.spellcheck_rounded,
          title: 'Anlam + Baş Harf Seslendirmesi',
          detail:
              'Kelime Avı ve 27-Soru oturumlarında her anlam ipucunun ardından kelimenin baş harfi de seslendiriliyor.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.wb_sunny_rounded,
          title: 'Fırınlanmış Medrese Işıkları',
          detail:
              'Medrese Kütüphanesi ve Taçkapı sahneleri Blender Cycles ışık haritalarıyla daha gerçekçi ve akıcı hale getirildi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.leaderboard_rounded,
          title: 'Haftalık Liderlik & Kararlılık',
          detail:
              'Haftalık liderlik tablosu sıfırlaması ve ses önbelleği performansı iyileştirildi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.9.2',
      dateLabel: 'Aralık 2026',
      headline:
          'Anadolu Selçuklu 3B Koşu Alanı, Taçkapı & Tonozlu Medrese Kütüphanesi',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.landscape_rounded,
          title: 'Anadolu Selçuklu 3B Koşu Dünyası',
          detail:
              'Kesme taş viyadükler, geometrik yol dokuları, şafak gökyüzü ve uzak Harran kubbeleriyle tüm koşu sahnesi baştan tasarlandı.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.account_balance_rounded,
          title: 'Yeni 3B Engeller & Üç Katmanlı Taçkapı',
          detail:
              'Pazar tezgâhları, taş duvarlar, oyma ahşap engeller ve firuze çinili Selçuklu Taçkapısı gerçek 3B modellerle eklendi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.auto_stories_rounded,
          title: 'Tonozlu Medrese Kütüphanesi',
          detail:
              'Sivri kemerli taş tonoz, oyma ceviz kitaplık, fener ışıkları ve Selçuklu halısıyla sıcak bir ilim salonu oluşturuldu.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.9.1',
      dateLabel: 'Aralık 2026',
      headline: 'Yeni 3B Halil, Medrese Kütüphanesi & iOS Kararlılık İyileştirmesi',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.face_retouching_natural_rounded,
          title: 'Yenilenen 3B Halil & Sabit Koşu Takipçisi',
          detail:
              'Halil daha pürüzsüz yüz/sarık modeline kavuştu; koşu boyunca takipçi canavar aynı kalıp sonraki menzilde değişiyor.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.menu_book_rounded,
          title: 'Uyumlu 3B Medrese Kütüphanesi & Kadraj',
          detail:
              'Kütüphane renkleri koşu dünyasıyla bütünleştirildi, 3B ciltli kitaplar netleştirildi ve Halil ekranda tam görünür hale getirildi.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.verified_user_rounded,
          title: 'iOS Arka Plan & WebView Kararlılığı',
          detail:
              'iOS cihazlarda uygulamayı arka plana alırken yaşanabilen WebView çökmesi yaşam döngüsü korumasıyla giderildi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.9.0',
      dateLabel: 'Aralık 2026',
      headline: 'Gerçek 3B Koşu Arenası, Canlı 1v1 Düello & Sıralama Kutlaması',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.directions_run_rounded,
          title: 'Gerçek Zamanlı 3B Koşu & 5 Cehalet Yırtıcısı',
          detail:
              'Halil artık Selçuklu kemerli taş köprüde altın toplayarak oturum süresi kazanıyor; süren bitmeye yakın kubbeli Medrese Kapısı’na sığın!',
        ),
        ReleaseNoteHighlight(
          icon: Icons.groups_rounded,
          title: 'Canlı 1v1 Düello Bekleme Odası & Markalı Davet',
          detail:
              'Arkadaşına meydan okuduğunda ikiniz de hazır olunca eşzamanlı yarışın ve rakibin canlı ilerlemesini izleyin.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.emoji_events_rounded,
          title: 'Sıralama Yükselişi Kutlama Penceresi',
          detail:
              'Liderlik tablosunda veya Divan Ligi’nde basamak atladığınızda özel animasyonlu tebrik kartı sizi karşılar.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.8.1',
      dateLabel: 'Aralık 2026',
      headline: 'Oturum İçi Anlık Sessize Alma & Kolay Meydan Okuma Paylaşımı',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.volume_off_rounded,
          title: 'Tek Dokunuşla Oturum Sesi Kapatma',
          detail:
              'Tüm aktif oyun modlarının üst çubuğundan tek dokunuşla sesi kapatıp açın; uzun basarak müzik, efekt ve anlatımı ayrı ayarlayın.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.sports_kabaddi_rounded,
          title: 'Görünür Arkadaşına Meydan Oku Paneli',
          detail:
              'Ana Lobi, Profil ve 27 Soru özet ekranlarından meydan okuma kodunuzu kolayca kopyalayıp paylaşın veya gelen kodla düelloya girin.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.8.0',
      dateLabel: 'Aralık 2026',
      headline: 'Özel Ders Halkası, Lig Terfisi, Akıllı Tekrar & Sesli Sözlük',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.school_rounded,
          title: 'Özel Ders Halkası & Haftalık Lig Terfisi',
          detail:
              '30 kişiye kadar özel ders halkası kurun veya kodla katılın; haftalık Divan Ligi’nde gerçek terfi ve düşme deneyimi yaşayın.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.psychology_alt_rounded,
          title: 'Akıllı Tekrar (SM-2) & Çevrimdışı Ses Paketi',
          detail:
              'Unutmaya yüz tutan kelimeleri bilimsel aralıklarla tekrar edin ve tek dokunuşla çevrimdışı ses paketini indirin.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.menu_book_rounded,
          title: 'Külliyat Vecize Örnekleri & Kelime Telaffuzu',
          detail:
              'Sözlük kartlarında kelimenin Külliyat’ta geçtiği örnek vecizeleri görün ve telaffuzunu dinleyin.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.verified_user_rounded,
          title: 'Cühela Plus Doğrulama, Hesap Silme & Erişilebilirlik',
          detail:
              'Sunucu doğrulamalı Plus üyelik, tek dokunuşla hesap silme ve kapsamlı ekran okuyucu desteği eklendi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.7.0',
      dateLabel: 'Aralık 2026',
      headline: '5.840 Sesli Kelime, Haftalık Divan Ligi & Meydan Okuma',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.record_voice_over_rounded,
          title: '+3.000 Yeni Sesli Kelime',
          detail:
              'Toplam 5.840 kelimede doğal sesli anlam ve telaffuz anlatımı.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.groups_rounded,
          title: 'Haftalık 20’li Divan Ligi',
          detail:
              'Her hafta 20 kişilik gerçek oyuncu gruplarında adil kademe yarışı.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.sports_kabaddi_rounded,
          title: 'Arkadaşına Meydan Oku',
          detail:
              'Aynı 27 Soru oturumunu meydan okuma koduyla paylaşıp birebir yarışın.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.notifications_active_rounded,
          title: 'Hızlı Başlangıç & Günlük Hatırlatma',
          detail:
              'İlk açılışta hızlı örnek tur ve isteğe bağlı günlük çalışma hatırlatması.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.6.1',
      dateLabel: 'Aralık 2026',
      headline: 'Kusursuz Seslendirme & Hızlı Hesap Girişi',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.volume_up_rounded,
          title: '27 Soru’da Kesintisiz Seslendirme',
          detail:
              'Her soruda anlam ve doğru seçilen kelimeler eksiksiz seslendirilir; kelime bitmeden sıradaki soruya geçmez.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.login_rounded,
          title: 'İlk Açılışta Google ve Apple Girişi',
          detail:
              'Oyunu ilk açtığınızda Google veya Apple hesabınızla hemen giriş yapabilir, varsa kayıtlı ilerlemenizi tek dokunuşla geri yükleyebilirsiniz.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.badge_rounded,
          title: 'Kişiye Özel Oyuncu Adı',
          detail:
              'Sıralamada her oyuncu adı artık tek kişiye aittir; aynı adla birden fazla hesap oluşması engellendi.',
        ),
      ],
    ),
    ReleaseNoteEntry(
      version: '4.6.0',
      dateLabel: 'Aralık 2026',
      headline: 'Sesli Anlatım, Çoklu 27 Soru & Puan Sıralaması',
      highlights: [
        ReleaseNoteHighlight(
          icon: Icons.record_voice_over_rounded,
          title: 'Sesli Kelime ve Anlam Dinleme',
          detail:
              'Oturumlarda kelimelerin anlamlarını ve bulduğunuz kelimeleri sesli dinleyebilir, dilediğinizde hoparlör tuşuyla tekrar çalabilirsiniz.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.autorenew_rounded,
          title: 'Günde Birden Fazla 27 Soru',
          detail:
              '27 Soru yarışmasını artık gün içinde yeni kelimelerle dilediğiniz kadar oynayabilir, geri sayım başlamadan önce ipucunu rahatça dinleyebilirsiniz.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.emoji_events_rounded,
          title: 'Teşvik Edici Puan Sıralaması',
          detail:
              'Sıralamalar artık kazanılan puana göre hesaplanıyor. Bugün, Bu Hafta ve Genel sekmeleriyle tamamladığınız her oturum puanınızı büyütür.',
        ),
        ReleaseNoteHighlight(
          icon: Icons.all_inclusive_rounded,
          title: 'Kelime Oturumunda Süresiz Devam',
          detail:
              'Kelime avı oturumlarında iki kez ek süre aldıktan sonra tüm kelimeleri bulana kadar zaman baskısı olmadan devam edebilirsiniz.',
        ),
      ],
    ),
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
