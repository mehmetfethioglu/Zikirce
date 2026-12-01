import 'package:flutter/material.dart';
import '../domain/user_guide_models.dart';

/// Kullanım kılavuzu kategorileri, vitrin kartları, 20 rehber adımı ve 5 SSS kataloğu.
class UserGuideCatalog {
  static const List<GuideCategoryItem> categories = [
    (id: 'all', emoji: '🔍', labelTr: 'Tümü', labelEn: 'All'),
    (id: 'zikir', emoji: '📿', labelTr: 'Zikir & Tesbihat', labelEn: 'Dhikr & Tasbihat'),
    (id: 'kuran', emoji: '📖', labelTr: 'Kur\'ân & Külliyat', labelEn: 'Quran & Corpus'),
    (id: 'hatim_ezber', emoji: '🎧', labelTr: 'Hatim & Hafızlık', labelEn: 'Khatm & Hifz'),
    (id: 'namaz', emoji: '🕌', labelTr: 'Namaz, Kaza & İlmihal', labelEn: 'Prayer, Qada & Fiqh'),
    (id: 'sistem', emoji: '📊', labelTr: 'Panel, Seri & Sistem', labelEn: 'Dashboard, Streak & System'),
  ];

  static const List<ShowcaseCardItem> showcaseItems = [
    ShowcaseCardItem(
      badgeTr: 'MUSHAF & SESLİ TİLAVET',
      badgeEn: 'MUSHAF & AUDIO RECITATION',
      titleTr: '4 Modlu Mushaf & Ok ile Kelime Takibi',
      titleEn: '4-Mode Mushaf & Arrow Word Tracking',
      descTr:
          'Mushaf | Âyet + Meâl | 7 Meâl Kıyaslama | 5 Klasik Tefsir ve sesli tilavette satır zıplatmayan hilâl uçlu Ok ile Takip / Kelime Vurgulama simülasyonu.',
      descEn:
          'Mushaf | Ayah + Translation | 7-Translation Comparison | 5 Classical Tafsirs with zero-layout-shift Crescent Arrow Tracking & Word Highlighting.',
      pillsTr: ['Mushaf', 'Âyet + Meâl', '7 Meâl Kıyaslama', '5 Klasik Tefsir', 'Ok ile Takip'],
      pillsEn: ['Mushaf', 'Ayah + Meal', '7 Translations', '5 Tafsirs', 'Arrow Pointer'],
      buttonTr: 'Mushaf\'ı Aç ➔',
      buttonEn: 'Open Mushaf ➔',
      route: '/mushaf?page=1',
      icon: Icons.auto_stories_rounded,
      accentTint: Color(0xFF10B981),
      showTrackingPreview: true,
    ),
    ShowcaseCardItem(
      badgeTr: 'İSLÂMÎ İLİMLER KÜLLİYATI',
      badgeEn: 'ISLAMIC SCIENCES CORPUS',
      titleTr: '23 Eserlik İslâmî İlimler Külliyatı',
      titleEn: '23-Volume Islamic Sciences Library',
      descTr:
          'Kütüb-i Sitte (Buhârî, Müslim, Tirmizî, Ebû Dâvûd, Nesâî, İbn Mâce, Riyâzü\'s-Sâlihîn), 5 Klasik Tefsir (Kur\'ân Yolu, Râzî, Mâtürîdî, Keşşâf, Beyzâvî) ve DİB Tashihli Risale-i Nur Külliyatı + 4 renk metin vurgulama & ayraç.',
      descEn:
          'Kutub al-Sittah (Bukhari, Muslim, Tirmidhi, Abu Dawud, Nasa\'i, Ibn Majah, Riyad as-Salihin), 5 Classical Tafsirs, and Risale-i Nur Collection + 4-color text highlighting & bookmarks.',
      pillsTr: ['Kütüb-i Sitte', '5 Klasik Tefsir', 'Risale-i Nur', '4 Renk Vurgu & Ayraç'],
      pillsEn: ['Kutub al-Sittah', '5 Classical Tafsirs', 'Risale-i Nur', '4-Color Highlights'],
      buttonTr: 'Külliyat\'a Git ➔',
      buttonEn: 'Go to Corpus ➔',
      route: '/kuran',
      icon: Icons.local_library_rounded,
      accentTint: Color(0xFFD97706),
    ),
    ShowcaseCardItem(
      badgeTr: 'AKILLI TESBİHAT & FAZİLET',
      badgeEn: 'SMART TASBIH & VIRTUES',
      titleTr: 'Akıllı Zikirmatik, Odak Modu & 146 Sahih Zikir',
      titleEn: 'Smart Dhikr Counter, Focus Mode & 146 Sahih Dhikrs',
      descTr:
          'Bülbül/Kumru sesli dairesel tesbih, gece zikri için tam ekran Odak Modu, sahih hadis/âyet fazilet çekmecesi, fiziksel zikirmatikten sayı aktarma ve Manevi Paylaşım Stüdyosu.',
      descEn:
          'Nightingale/Dove acoustic circular tasbih, full-screen night Focus Mode, authentic Hadith/Quran virtue drawer, physical counter import, and Spiritual Share Studio.',
      pillsTr: ['Bülbül & Kumru Sesi', 'Odak Modu', '146 Sahih Zikir', 'Paylaşım Stüdyosu'],
      pillsEn: ['Nightingale Sound', 'Focus Mode', '146 Sahih Dhikrs', 'Sharing Studio'],
      buttonTr: 'Zikirmatik\'i Aç ➔',
      buttonEn: 'Open Dhikr Counter ➔',
      route: '/zikir',
      icon: Icons.fingerprint_rounded,
      accentTint: Color(0xFF059669),
    ),
    ShowcaseCardItem(
      badgeTr: 'TALİM & HAFIZLIK EĞİTİMİ',
      badgeEn: 'RECITATION & HIFZ TRAINING',
      titleTr: '5 İnteraktif Hafızlık & Talim Modu',
      titleEn: '5 Interactive Hifz & Recitation Modes',
      descTr:
          'Kelime Takipli Dinleme (arka planda/kilit ekranında kesintisiz), Kelime Bulmaca, Boşluk Doldurma, Sonraki Âyet ve Hafızlık Takibi ile sağlam ezber.',
      descEn:
          'Word-Tracked Listening (gapless background & lock-screen playback), Word Puzzle, Fill in the Blanks, Next Ayah quiz, and Hifz Progress Tracker.',
      pillsTr: ['Kelime Takipli Dinleme', 'Kelime Bulmaca', 'Boşluk Doldurma', 'Arka Plan Ses'],
      pillsEn: ['Word-Tracked Audio', 'Word Puzzle', 'Fill in Blanks', 'Background Audio'],
      buttonTr: 'Kur\'ân & Talim\'e Git ➔',
      buttonEn: 'Go to Quran & Talim ➔',
      route: '/kuran',
      icon: Icons.headphones_rounded,
      accentTint: Color(0xFF2563EB),
    ),
    ShowcaseCardItem(
      badgeTr: 'VAKİT, KAZA & İLMİHAL',
      badgeEn: 'PRAYER, QADA & FIQH',
      titleTr: 'Hassas Vakitler, Kaza Havuzu & 32 Farz İlmihal',
      titleEn: 'Precise Times, Qada Pool & 32 Fard Fiqh Library',
      descTr:
          'Selçuklu analog namaz saati, vakit çıkmadan önce "Namazınızı Kıldınız mı?" hatırlatıcısı, Kaza Eritme Havuzu, Kıble Pusulası ve 32 Farz İlmihal Rehberi.',
      descEn:
          'Seljuk analog prayer clock, pre-exit "Did you pray?" smart reminder, Qada Debt Melting Pool, Qibla Compass, and 32 Fard Fiqh Manual.',
      pillsTr: ['Selçuklu Analog Saat', 'Kaza Havuzu', 'Kıble Pusulası', '32 Farz İlmihal'],
      pillsEn: ['Seljuk Analog Clock', 'Qada Pool', 'Qibla Compass', '32 Fard Fiqh'],
      buttonTr: 'Namaz Vakitleri\'ne Git ➔',
      buttonEn: 'Go to Prayer Times ➔',
      route: '/namaz',
      icon: Icons.mosque_rounded,
      accentTint: Color(0xFF7C3AED),
    ),
  ];

  static const List<GuideStepItem> guideItems = [
    GuideStepItem(
      id: 1,
      categoryId: 'zikir',
      iconEmoji: '📿',
      iconData: Icons.fingerprint_rounded,
      titleTr: '1. Zikir Çekme, Hedef & Sonsuz Mod',
      titleEn: '1. Counting Dhikr, Target & Endless Mode',
      summaryTr:
          'Dairesel tesbih halkası, akustik ses modları (Bülbül, Kumru, Klasik) ve Hedefli/Sonsuz sayaç kullanımı.',
      summaryEn:
          'Circular tasbih ring, acoustic sound modes (Nightingale, Dove, Classic), and Target/Endless counter usage.',
      stepsTr: [
        'Zikirmatik ekranındaki büyük dairesel tesbih halkasına dokunarak (masaüstünde Boşluk tuşu veya fare tekerleği ile) zikir çekin.',
        'Ekranın sol ve sağ yanındaki hızlı kontrol kulelerinden Ses (Bülbül, Kumru, Klasik Tıklama, Sessiz) ve Titreşim (Hafif, Orta, Güçlü) modunu anında değiştirin.',
        'Hedefli modda (ör. 33, 99, 100) hedefe ulaştığınızda özel titreşim ve tebrik bildirimi alırsınız; "Sonsuz (∞)" moduna geçerek sınır olmadan tesbihat yapabilirsiniz.',
        'Sayacı sıfırlamak veya mevcut turu kaydetmek için kontrol kulesindeki sıfırlama (↺) butonunu kullanın.',
      ],
      stepsEn: [
        'Tap anywhere on the central circular tasbih ring (or use Spacebar / mouse wheel on desktop) to increment your dhikr count.',
        'Use the left and right quick-control towers to toggle Sound (Nightingale, Dove, Classic Click, Silent) and Vibration intensity.',
        'In Target mode (e.g., 33, 99, 100), receive celebratory haptic feedback upon completion, or switch to Endless (∞) mode for unrestricted counting.',
        'Tap the reset (↺) button on the control tower whenever you wish to reset the current round.',
      ],
      proTipTr:
          'Gözünüz ekrana bakmadan zikir çekerken her 33\'lük devirde farklı bir titreşim deseni hissedersiniz; böylece tesbihi elinizde tutuyormuş gibi takip edebilirsiniz.',
      proTipEn:
          'When counting without looking at the screen, every 33rd bead triggers a distinct haptic pulse so you can track rounds by touch alone.',
      actionLabelTr: 'Zikirmatik\'i Aç',
      actionLabelEn: 'Open Dhikr Counter',
      route: '/zikir',
      searchKeywords: ['zikir', 'tesbih', 'bülbül', 'kumru', 'ses', 'titreşim', 'sonsuz', 'hedef', 'sayaç'],
    ),
    GuideStepItem(
      id: 2,
      categoryId: 'zikir',
      iconEmoji: '🌙',
      iconData: Icons.center_focus_strong_rounded,
      titleTr: '2. Odak Modu (Tam Ekran Gece Zikri)',
      titleEn: '2. Focus Mode (Full-Screen Night Dhikr)',
      summaryTr:
          'Alt menüyü ve dikkat dağıtıcı tüm öğeleri gizleyerek dev sayaçla huşû içinde tesbihat yapma.',
      summaryEn:
          'Hide the bottom navigation bar and distractions to perform dhikr in serenity with a giant counter.',
      stepsTr: [
        'Zikirmatik ekranının üst kontrol şeridinde yer alan "Odak Modu" (ekran genişletme) ikonuna dokunun.',
        'Alt navigasyon çubuğu ve yan paneller gizlenir; ekranda yalnızca okuduğunuz zikrin Arapça/Türkçe metni ve dev sayaç kalır.',
        'Gece karanlığında göz yormadan ekranın herhangi bir yerine dokunarak zikir çekmeye devam edin.',
        'Normal görünüme dönmek için üstteki "Odak Modundan Çık" butonuna dokunmanız yeterlidir.',
      ],
      stepsEn: [
        'Tap the "Focus Mode" (expand icon) located in the top control bar of the Dhikr Counter screen.',
        'The bottom navigation bar and side panels gracefully hide, leaving only the dhikr text and an oversized counter.',
        'Tap anywhere on the dimmed canvas during night worship without straining your eyes.',
        'Tap the top exit button anytime to restore the standard interface.',
      ],
      proTipTr:
          'Odak Modu\'nu "Koyu (Kahve Gece)" veya "Gece Mavisi" temasıyla birlikte kullandığınızda OLED ekranlarda pil tasarrufu maksimuma çıkar.',
      proTipEn:
          'Pairing Focus Mode with the "Dark Coffee" or "Midnight Blue" theme maximizes battery savings on OLED displays.',
      actionLabelTr: 'Zikirmatik\'te Dene',
      actionLabelEn: 'Try in Dhikr Counter',
      route: '/zikir',
      searchKeywords: ['odak', 'focus', 'gece', 'tam ekran', 'gizle', 'huşu'],
    ),
    GuideStepItem(
      id: 3,
      categoryId: 'zikir',
      iconEmoji: '📜',
      iconData: Icons.auto_awesome_rounded,
      titleTr: '3. Sahih Fazilet, Hadis & Âyet Kaynakları (146 Zikir)',
      titleEn: '3. Authentic Virtues, Hadith & Quran Sources (146 Dhikrs)',
      summaryTr:
          '36 Peygamber duası, 12 Hadis zikri ve 99 Esmâü\'l-Hüsnâ\'nın Kütüb-i Sitte kaynakları ve tasavvufî şerhleri.',
      summaryEn:
          'Explore Kutub al-Sittah references and spiritual commentaries for 36 Prophetic Duas, 12 Hadith Dhikrs, and 99 Asma ul-Husna.',
      stepsTr: [
        'Zikirmatik ekranında üstteki zikir başlığına/kutusuna dokunarak Zikir Seçim Çekmecesi\'ni açın.',
        'Açılan Fazilet ve Şerh çekmecesinde zikrin Arapça harekeli metnini, Türkçe okunuşunu ve sahih meâlini okuyun.',
        'Dualar kategorisindeki 36 peygamber duasının Kur\'ân sûre/âyet referanslarını; Esmâü\'l-Hüsnâ ve Hadis zikirlerinin Buhârî, Müslim, Tirmizî, Ebû Dâvûd, Nesâî ve İbn Mâce kaynaklarını inceleyin.',
        'Dilerseniz bu fazilet metnini doğrudan "Paylaş" butonuyla manevi kart olarak sevdiklerinize gönderin.',
      ],
      stepsEn: [
        'Tap the dhikr title card at the top of the counter screen to open the Dhikr Selection Sheet.',
        'Read the vocalized Arabic text, transliteration, and authentic translation inside the Virtue & Commentary drawer.',
        'Review exact Quranic Surah/Ayah citations for 36 Prophetic Duas and Kutub al-Sittah Hadith references for 99 Names of Allah.',
        'Tap "Share" to turn any dhikr and its authentic source into a high-resolution spiritual card.',
      ],
      proTipTr:
          'Zikir Seçim Çekmecesi\'nde kategori sekmelerini (Esmâü\'l-Hüsnâ, Dualar, Hadislerden, Sabah-Akşam) kullanarak o vakte uygun tesbihatı saniyeler içinde seçebilirsiniz.',
      proTipEn:
          'Use the category tabs in the Dhikr Selection Sheet (Asma ul-Husna, Duas, From Hadith, Morning-Evening) to quickly pick the right litany for the time of day.',
      actionLabelTr: 'Zikir Listesi\'ni Aç',
      actionLabelEn: 'Open Dhikr List',
      route: '/zikir?openSheet=1',
      searchKeywords: ['fazilet', 'hadis', 'esma', 'esmaül hüsna', 'dua', 'buhari', 'müslim', '146', 'kaynak', 'mana'],
    ),
    GuideStepItem(
      id: 4,
      categoryId: 'zikir',
      iconEmoji: '📥',
      iconData: Icons.playlist_add_check_circle_rounded,
      titleTr: '4. Özel Zikir Ekleme & Fiziksel Zikirmatikten Aktarma',
      titleEn: '4. Custom Dhikrs & Importing from Physical Counter',
      summaryTr:
          'Kendi virdinizi oluşturma ve elinizdeki fiziksel tesbihte/zikirmatikte çektiğiniz sayıyı uygulamaya aktarma.',
      summaryEn:
          'Create personal litanies and import counts from your physical hand counter or prayer beads.',
      stepsTr: [
        'Zikirmatik ekranında üstteki zikir başlığına dokunarak Zikir Seçim Çekmecesi\'ni açın ve sağ üstteki "+" (Yeni Zikir Ekle) butonuna dokunun.',
        'Zikir adını, isteğe bağlı Arapça metnini, anlamını, günlük hedef sayısını ve kategorisini girerek kendi özel zikrinizi kaydedin.',
        'Elinizdeki fiziksel tesbihte veya yüzük zikirmatikte çektiğiniz sayıyı eklemek için zikir kartındaki "Arşiv / Sayı Ekle (📥)" ikonuna dokunun.',
        'Çektiğiniz adedi yazıp onayladığınızda sayı hem o zikrin toplamına hem de günlük/haftalık istatistiklerinize anında eklenir.',
      ],
      stepsEn: [
        'Open the Dhikr Selection Sheet from the counter screen header and tap the "+" (Add New Dhikr) button at the top right.',
        'Enter the dhikr title, optional Arabic script, meaning, target count, and category to save your custom litany.',
        'To import counts from a physical ring counter or prayer beads, tap the "Import Count (📥)" icon on any dhikr card.',
        'Enter the number you recited; it will immediately be added to your daily statistics and total dhikr history.',
      ],
      proTipTr:
          'Dışarıda yürürken yüzük zikirmatikle çektiğiniz binlerce salavatı akşam tek dokunuşla Zikirce\'ye aktararak günlük serinizi (streak) koruyabilirsiniz.',
      proTipEn:
          'You can count on a physical ring counter during the day and import the total in the evening with a single tap to keep your daily streak alive.',
      actionLabelTr: 'Zikir Listesi\'ne Git',
      actionLabelEn: 'Go to Dhikr List',
      route: '/zikir?openSheet=1',
      searchKeywords: ['özel zikir', 'ekle', 'fiziksel', 'aktarma', 'arşiv', 'sayı ekle', 'yüzük', 'tesbih'],
    ),
    GuideStepItem(
      id: 5,
      categoryId: 'zikir',
      iconEmoji: '🎨',
      iconData: Icons.share_rounded,
      titleTr: '5. Manevi Paylaşım Stüdyosu (Story & Kare Kartlar)',
      titleEn: '5. Spiritual Sharing Studio (Story & Square Cards)',
      summaryTr:
          'Zikir, seri ve istatistiklerinizi Story (9:16) veya Kare (1:1) formatında, Cuma/Kandil rozetleriyle paylaşma.',
      summaryEn:
          'Share your dhikr, streak, and stats in Story (9:16) or Square (1:1) format with Friday/Kandil badges.',
      stepsTr: [
        'Zikirmatik, Zikir Listesi veya Panel ekranındaki "Paylaş" ikonuna dokunarak Manevi Paylaşım Stüdyosu\'nu açın.',
        'Üstten kart formatını seçin: Instagram/WhatsApp Durum için "Story (9:16)" veya gönderi/sohbet için "Kare (1:1)".',
        'Tahrir/Selçuklu sanat temalarından birini seçin; Cuma veya Kandil günlerinde otomatik eklenen tebrik rozetlerini ve âyet/hadis alıntılarını önizleyin.',
        '"Paylaş" butonuyla 4x yüksek çözünürlüklü (kesintisiz/taşmasız) PNG kartı WhatsApp, Instagram veya Telegram\'a gönderin.',
      ],
      stepsEn: [
        'Tap the "Share" icon on the Counter, Dhikr List, or Dashboard screen to launch the Spiritual Sharing Studio.',
        'Choose your aspect ratio: "Story (9:16)" for WhatsApp/Instagram Stories or "Square (1:1)" for feeds and chats.',
        'Pick from Tahrir/Seljuk artistic themes and preview automatic Friday/Holy Night badges with full Quran/Hadith citations.',
        'Tap "Share" to export a crisp 4x high-resolution PNG card directly to WhatsApp, Instagram, or Telegram.',
      ],
      proTipTr:
          'Günlük zikir, namaz veya Kur\'ân hedefinizi tamamladığınızda açılan tebrik penceresinden tek dokunuşla o güne özel başarı kartı oluşturabilirsiniz.',
      proTipEn:
          'Whenever you complete your daily dhikr, prayer, or Quran goal, the celebration prompt lets you generate a milestone card in one tap.',
      actionLabelTr: 'Paylaşım Stüdyosu\'nu Aç',
      actionLabelEn: 'Open Sharing Studio',
      route: 'ACTION_SHARE_STUDIO',
      searchKeywords: ['paylaş', 'story', 'hikaye', 'kare', 'cuma', 'kandil', 'kart', 'stüdyo', 'instagram', 'whatsapp'],
    ),
    GuideStepItem(
      id: 6,
      categoryId: 'kuran',
      iconEmoji: '📖',
      iconData: Icons.menu_book_rounded,
      titleTr: '6. 4 Modlu Kur\'ân Okuma (Mushaf / Âyet+Meâl / Meâl / Tefsir)',
      titleEn: '6. 4-Mode Quran Reading (Mushaf / Ayah+Meal / Meal / Tafsir)',
      summaryTr:
          'Tek ekranda Diyanet Mushaf düzeni, satır altı Âyet+Meâl, akıcı Tahrir kitap meâli ve sayfa içi Tefsir modu.',
      summaryEn:
          'Switch seamlessly between Diyanet Mushaf layout, Ayah+Translation, Tahrir book-style translation, and inline Tafsir.',
      stepsTr: [
        'Alt menüden "Kur\'ân" (5. sekme) ekranına gidin ve "Mushaf Oku" kartına veya istediğiniz sûreye/cüze dokunun.',
        'Mushaf ekranının üst barındaki 4\'lü mod seçiciyi kullanın: "Mushaf" (tam sayfa Arapça), "Âyet+Meâl", "Meâl" veya "Tefsir".',
        '"Meâl" modunda ister Tahrir stili akıcı kitap paragrafları halinde, ister âyet kartları halinde Türkçe meâl okuyun.',
        'Üst bardaki "Aa" butonuna dokunarak Arapça (AmasyaAbay) ve Türkçe yazı boyutlarını, satır aralıklarını ve görünüm temasını kendinize göre ayarlayın.',
      ],
      stepsEn: [
        'Open the "Quran" tab (5th tab) and tap "Read Mushaf" or select any Surah/Juz from the grid.',
        'Use the 4-way mode switcher in the top bar: "Mushaf" (full Arabic page), "Ayah+Meal", "Meal", or "Tafsir".',
        'In "Meal" mode, toggle between flowing Tahrir book-style paragraphs and structured verse cards.',
        'Tap the "Aa" button in the top bar to customize Arabic (AmasyaAbay) and translation font sizes, line spacing, and reading themes.',
      ],
      proTipTr:
          'Sûre başlıklarındaki bilgi (ℹ️) rozetine dokunarak o sûrenin nüzul sebebini, faziletini ve ana konularını özetleyen Sûre Tanıtım kartını okuyabilirsiniz.',
      proTipEn:
          'Tap the info (ℹ️) badge on any Surah header to read its revelation background, virtues, and key themes.',
      actionLabelTr: 'Mushaf\'ı Aç',
      actionLabelEn: 'Open Mushaf',
      route: '/mushaf?page=1',
      searchKeywords: ['mushaf', 'kuran', 'okuma', '4 mod', 'ayet', 'meal', 'tefsir', 'font', 'punto', 'aa'],
    ),
    GuideStepItem(
      id: 7,
      categoryId: 'kuran',
      iconEmoji: '🏹',
      iconData: Icons.ads_click_rounded,
      titleTr: '7. Kelime Vurgulama & Ok ile Takip (İşaretçi Sistemi)',
      titleEn: '7. Word Highlighting & Crescent Arrow Pointer Tracking',
      summaryTr:
          'Sesli tilavet sırasında okunan kelimenin renkli vurgulanması veya satır zıplatmayan hilâl uçlu Ok ile Takip.',
      summaryEn:
          'Highlight the active spoken word or track it with a smooth crescent-tipped arrow underneath without shifting lines.',
      stepsTr: [
        'Mushaf, Mukabele veya Kelime Takipli Dinleme ekranında alt oynatıcıdan "Oynat (▶)" butonuna basarak sesli tilaveti başlatın.',
        'Kâri (Osman Şahin) âyeti okurken, gerçek MP3 ses dalgası senkronizasyonu ile okunan Arapça kelime anlık olarak takip edilir.',
        'Takip stilini değiştirmek için Mushaf üst barındaki "Aa" çekmecesini açın veya "Ayarlar > Kur\'ân-ı Kerîm" bölümüne gidin.',
        '"Kelime İşaretleme (Vurgulu)" veya satır yüksekliğini hiç değiştirmeden kelimenin tam altında süzülen "Ok ile Takip (İşaretçi)" modundan dilediğinizi seçin.',
      ],
      stepsEn: [
        'Press "Play (▶)" on the bottom audio bar in Mushaf, Mukabele, or Word-Tracked Listening screens.',
        'As the reciter reads, acoustic waveform timestamps track each exact Arabic word in real time.',
        'To switch tracking styles, open the "Aa" typography drawer in Mushaf or visit "Settings > Quran".',
        'Choose between "Word Highlighting" or the zero-layout-shift "Arrow Pointer" that glides smoothly beneath the active word.',
      ],
      proTipTr:
          'Ok ile Takip (İşaretçi) modu, geleneksel rahle başı Kur\'ân eğitimindeki "hilâl uçlu elifbâ işaretçisi" hissiyatını dijital ekrana taşır ve göz takibini çok kolaylaştırır.',
      proTipEn:
          'The Crescent Arrow Pointer replicates the traditional wooden Quran pointer used in classical study circles, keeping line heights 100% stable.',
      actionLabelTr: 'Mushaf\'ta Gör',
      actionLabelEn: 'Try in Mushaf',
      route: '/mushaf?page=1',
      searchKeywords: ['ok ile takip', 'işaretçi', 'kelime takip', 'vurgulama', 'sesli', 'tilavet', 'hilal', 'ok', 'senkron'],
    ),
    GuideStepItem(
      id: 8,
      categoryId: 'kuran',
      iconEmoji: '⚖️',
      iconData: Icons.compare_arrows_rounded,
      titleTr: '8. 7 Türkçe Meâl Kıyaslama & 5 Klasik Tefsir Kütüphanesi',
      titleEn: '8. 7 Turkish Translations Comparison & 5 Classical Tafsirs',
      summaryTr:
          '7 seçkin meâli alt alta kıyaslama ve Kur\'ân Yolu, Râzî, Mâtürîdî, Keşşâf ve Beyzâvî tefsirlerini okuma.',
      summaryEn:
          'Compare 7 translations side-by-side and read full-text Kur\'an Yolu, Razi, Maturidi, Kashshaf, and Baydawi tafsirs.',
      stepsTr: [
        'Mushaf\'ta herhangi bir âyete dokunun veya "Aa" görünüm menüsünden aktif meâl kaynağını seçin (Diyanet, Elmalılı Orijinal/Sadeleştirilmiş, Hasan Basri Çantay, TDV, Ali Fikri Yavuz, Suat Yıldırım + Türkçe Okunuş).',
        'Bir âyetin farklı âlimlerce nasıl tercüme edildiğini görmek için âyet menüsünden "Meâl Karşılaştırma" seçeneğine dokunun.',
        'Derinlemesine âyet açıklaması için üst bardan "Tefsir" moduna geçin veya âyet detayından "Tefsir Oku" çekmecesini açın.',
        '5 büyük tefsir kaynağından (DİB Kur\'ân Yolu, Fahreddin er-Râzî Mefâtîhu\'l-Gayb, İmam Mâtürîdî Te\'vîlâtü\'l-Kur\'ân, Zemahşerî el-Keşşâf, Beyzâvî Envârü\'t-Tenzîl) dilediğinizi seçip tam metin okuyun.',
      ],
      stepsEn: [
        'Tap any verse in Mushaf or open the "Aa" menu to select from 7 Turkish translations plus Latin transliteration.',
        'Select "Compare Translations" on any verse to view multiple scholars\' renderings side by side.',
        'Switch to the top "Tafsir" mode or tap "Read Tafsir" on a verse to access deep exegesis.',
        'Switch freely between 5 complete classical tafsirs: Kur\'an Yolu, Fakhr al-Din al-Razi, Imam al-Maturidi, al-Zamakhshari (Kashshaf), and al-Baydawi.',
      ],
      proTipTr:
          'Seçtiğiniz tefsir kaynağı ilk açılışta saniyeler içinde cihazınıza indirilir ve sonrasında internet bağlantısı olmadan (çevrimdışı) 6.236 âyetin tamamında çalışır.',
      proTipEn:
          'Each Tafsir volume downloads automatically in seconds on first use and works 100% offline across all 6,236 verses thereafter.',
      actionLabelTr: 'Kur\'ân Sayfasına Git',
      actionLabelEn: 'Go to Quran Page',
      route: '/kuran',
      searchKeywords: ['meal', 'kıyaslama', 'karşılaştırma', 'tefsir', 'razi', 'maturidi', 'keşşaf', 'beyzavi', 'kuran yolu', 'elmalılı', 'diyanet'],
    ),
    GuideStepItem(
      id: 9,
      categoryId: 'kuran',
      iconEmoji: '📚',
      iconData: Icons.bookmarks_rounded,
      titleTr: '9. 23 Eserlik Külliyat Okuyucu, Vurgulama & Ayraç',
      titleEn: '9. 23-Volume Corpus Reader, 4-Color Highlights & Bookmarks',
      summaryTr:
          'Kütüb-i Sitte, 5 Tefsir ve DİB Tashihli Risale-i Nur Külliyatı\'nda kitap okuma, 4 renk kalemle çizme ve raf düzenleme.',
      summaryEn:
          'Read Kutub al-Sittah, 5 Tafsirs, and Risale-i Nur on the wooden bookshelf with 4-color highlights, bookmarks, and custom bindings.',
      stepsTr: [
        'Kur\'ân sayfasındaki ahşap "Külliyat" rafından Kütüb-i Sitte (Buhârî, Müslim, Tirmizî, Ebû Dâvûd, Nesâî, İbn Mâce, Riyâzü\'s-Sâlihîn) veya Risale-i Nur (Sözler, Mektubat, Lem\'alar, Şuâlar vb.) eserlerinden birine dokunun.',
        'Rafın sağ üstündeki "Düzenle" butonuna dokunarak kitapların raf sırasını, cilt/kapak renklerini ve sayfa tipografisini özelleştirin.',
        'Kitap okurken önemli bir cümleye basılı tutup metni seçin; açılan menüden 4 farklı renkle (Altın, Zümrüt, Mercan, Gök Mavisi) metni vurgulayın veya Paylaşım Kartı oluşturun.',
        'Üst bardaki Ayraç (🔖) ikonuna dokunarak önemli sayfalara notlu ayraç ekleyin ve İçindekiler/Arama panelinden tüm vurgularınıza tek tıkla ulaşın.',
      ],
      stepsEn: [
        'On the Quran screen, browse the "Külliyat" bookshelf and tap any volume from Kutub al-Sittah, Classical Tafsirs, or Risale-i Nur.',
        'Tap "Edit" at the top right of the shelf to customize book order, leather binding colors, and page typography.',
        'Long-press to select text inside any book, then highlight it in 4 colors (Gold, Emerald, Coral, Sky Blue) or share it as an art card.',
        'Tap the Bookmark (🔖) icon to save pages and access all your saved highlights and bookmarks from the index drawer.',
      ],
      proTipTr:
          'Tefsir ciltlerini Külliyat rafından açtığınızda her sayfa doğrudan 1 âyete (1..6236) karşılık gelir; sûre ve âyet seçerek istediğiniz âyetin tefsirine anında gidebilirsiniz.',
      proTipEn:
          'When opening Tafsir volumes from the bookshelf, pages map 1-to-1 with the 6,236 Quran verses so you can jump straight to any Surah and Ayah.',
      actionLabelTr: 'Külliyat Rafını Aç',
      actionLabelEn: 'Open Corpus Bookshelf',
      route: '/kuran',
      searchKeywords: ['külliyat', 'kitap', 'buhari', 'müslim', 'risale', 'sözler', 'mektubat', 'vurgulama', 'ayraç', 'cilt', 'raf'],
    ),
    GuideStepItem(
      id: 10,
      categoryId: 'hatim_ezber',
      iconEmoji: '🎧',
      iconData: Icons.record_voice_over_rounded,
      titleTr: '10. Şahsi Hatim, Sesli Mukabele & Hatim Duası',
      titleEn: '10. Personal Khatm, Audio Mukabele & Khatm Prayer',
      summaryTr:
          '30 cüzlük hatim takibi, sesli takipli Mukabele okuma, cüz kartına basılı tutarak dinleme ve Matbû Hatim Duası.',
      summaryEn:
          '30-Juz Khatm tracking, audio-synced Mukabele, long-press Juz listening, and traditional Khatm Prayer.',
      stepsTr: [
        'Kur\'ân ekranındaki "Hatim & Mukabele" bölümünden yeni bir Şahsi Hatim başlatın veya mevcut hatminize devam edin.',
        'Sesli takipli okuma için "Mukabele" modunu açın; sayfalar ve âyetler okundukça kelime kelime takip edilir ve cüz ilerlemeniz otomatik kaydedilir.',
        'Kur\'ân sayfasındaki 30 Cüz ızgarasında herhangi bir Cüz kartına basılı tutarak doğrudan o cüzü sesli dinlemeye başlayın.',
        'Hatminiz tamamlandığında otomatik açılan (veya Kur\'ân ekranındaki "Hatim Duası" kartından her zaman ulaşılabilen) 5 bölümlük Matbû Hatim ve Bağışlama Duası\'nı okuyun.',
      ],
      stepsEn: [
        'Start a new Personal Khatm or continue your active Khatm from the "Khatm & Mukabele" section on the Quran screen.',
        'Open "Mukabele" mode for audio-synced reading where verses are tracked word-by-word and your Juz progress saves automatically.',
        'Long-press any Juz card in the 30-Juz grid on the Quran screen to immediately start audio playback for that Juz.',
        'Read the 5-part traditional Khatm & Dedication Prayer ("Dua Khatm al-Quran"), which opens automatically upon completion or anytime from the Quran quick-access strip.',
      ],
      proTipTr:
          'Zikirce dışında (fiziksel Mushaf\'tan) yaptığınız hatimler için de Kur\'ân sayfasındaki "Hatim Duası" kartına dokunarak Arapça, okunuş ve Türkçe meâlli duayı okuyabilirsiniz.',
      proTipEn:
          'Even if you completed a Khatm on a physical printed Mushaf, you can open the "Khatm Prayer" card anytime from the Quran screen.',
      actionLabelTr: 'Mukabele\'yi Aç',
      actionLabelEn: 'Open Mukabele',
      route: '/mukabele?page=1',
      searchKeywords: ['hatim', 'mukabele', 'cüz', 'hatim duası', 'bağışlama', 'sesli hatim', 'dinle'],
    ),
    GuideStepItem(
      id: 11,
      categoryId: 'hatim_ezber',
      iconEmoji: '🧠',
      iconData: Icons.psychology_rounded,
      titleTr: '11. 5 İnteraktif Hafızlık & Talim Modu (Arka Plan Destekli)',
      titleEn: '11. 5 Interactive Hifz & Talim Modes (Background Audio)',
      summaryTr:
          'Kelime Takipli Dinleme, Kelime Bulmaca, Boşluk Doldurma, Sonraki Âyet testi ve kilit ekranında kesintisiz talim.',
      summaryEn:
          'Word-Tracked Listening, Word Puzzle, Fill in the Blanks, Next Ayah quiz, and gapless lock-screen playback.',
      stepsTr: [
        'Kur\'ân ekranındaki "Hafızlık & Talim" konsolundan 5 eğitim modundan birini seçin: Kelime Takipli Dinleme, Kelime Bulmaca, Boşluk Doldurma, Sonraki Âyet veya Hafızlık Takibi.',
        '"Kelime Takipli Dinleme" modunda sûre, sayfa, cüz veya âyet aralığı belirleyin; okuma hızını (0.75x - 1.5x) ve âyet tekrar sayısını (1x, 2x, 3x, 5x, ∞) ayarlayın.',
        'Ekranı kapatsanız veya başka uygulamaya geçseniz bile tilavet kesintisiz devam eder; Kilit Ekranı ve Dynamic Island üzerinden âyet geçişlerini kontrol edebilirsiniz.',
        '"Kelime Bulmaca" ve "Boşluk Doldurma" modlarında âyetin kelimelerini doğru sıraya dizerek ezberinizi oyunlaştırılmış testlerle pekiştirin.',
      ],
      stepsEn: [
        'Choose from 5 training modes on the Quran screen: Word-Tracked Listening, Word Puzzle, Fill in the Blanks, Next Ayah, or Hifz Tracker.',
        'In "Word-Tracked Listening", select a Surah, Page, Juz, or Ayah range, then set playback speed (0.75x–1.5x) and verse repeat count.',
        'Playback continues gaplessly when the screen is locked or in the background, with full Lock Screen & Dynamic Island media controls.',
        'Use "Word Puzzle" and "Fill in the Blanks" to test your memory by reconstructing verses word by word.',
      ],
      proTipTr:
          'Ezberlemek istediğiniz bir sayfayı "Kelime Takipli Dinleme" modunda 3 tekrar ve "Ok ile Takip" açık şekilde dinledikten sonra hemen "Kelime Bulmaca" moduna geçmek ezber süresini yarı yarıya kısaltır.',
      proTipEn:
          'Listening to a target page with 3x verse repeat and Arrow Tracking followed immediately by "Word Puzzle" cuts memorization time in half.',
      actionLabelTr: 'Hafızlık Ekranını Aç',
      actionLabelEn: 'Open Hifz Screen',
      route: '/ezber',
      searchKeywords: ['ezber', 'hafızlık', 'talim', 'kelime bulmaca', 'boşluk doldurma', 'sonraki ayet', 'arka plan', 'kilit ekranı', 'tekrar'],
    ),
    GuideStepItem(
      id: 12,
      categoryId: 'hatim_ezber',
      iconEmoji: '🙇',
      iconData: Icons.spa_rounded,
      titleTr: '12. Tilâvet Secdesi Rehberi & Secde Âyetleri Sayacı',
      titleEn: '12. Sajdah Tilawah Guide & Prostration Verses Tracker',
      summaryTr:
          'Kur\'ân\'daki 14 secde âyetini görüntüleme, okunan/yapılan secdeleri kaydetme ve adım adım uygulama rehberi.',
      summaryEn:
          'View all 14 prostration verses in the Quran, track pending/completed sajdahs, and read the step-by-step guide.',
      stepsTr: [
        'Kur\'ân sayfasının üst hızlı erişim şeridindeki "Tilâvet Secdesi" ikonuna dokunun.',
        'Kur\'ân-ı Kerîm\'de yer alan 14 secde âyetinin sûre, âyet ve cüz numaralarını liste halinde inceleyin.',
        'Okuduğunuz secde âyetlerini "+" ile kaydedin ve tilâvet secdesini yaptığınızda "Secde Yapıldı" olarak işaretleyip üzerinizdeki borcu takip edin.',
        'Rehber sekmesinden tilâvet secdesinin niyetini, rükünlerini ve okunacak tesbih dualarını ("Secede vechiye lillezî halakahû...") adım adım okuyun.',
      ],
      stepsEn: [
        'Tap the "Sajdah Tilawah" icon in the top quick-access ribbon of the Quran screen.',
        'Browse all 14 Quranic prostration verses with their exact Surah, Ayah, and Juz numbers.',
        'Log verses you have recited/heard and mark them as completed once you perform the prostration.',
        'Read the built-in step-by-step fiqh guide covering intention, posture, and authentic supplications.',
      ],
      proTipTr:
          'Mushaf\'ta veya Mukabele\'de secde âyeti bulunan bir sayfayı okurken sistem sizi zarif bir rozetle bilgilendirir.',
      proTipEn:
          'When reading a page containing a prostration verse in Mushaf or Mukabele, a subtle badge reminds you of the Sajdah verse.',
      actionLabelTr: 'Kur\'ân Ekranına Git',
      actionLabelEn: 'Go to Quran Screen',
      route: '/kuran',
      searchKeywords: ['tilavet secdesi', 'secde', '14 secde', 'secde ayetleri'],
    ),
    GuideStepItem(
      id: 13,
      categoryId: 'namaz',
      iconEmoji: '🕌',
      iconData: Icons.access_time_filled_rounded,
      titleTr: '13. Konum Seçimi, Selçuklu Analog Saati & Vakit Takibi',
      titleEn: '13. Location Selection, Seljuk Analog Clock & Prayer Tracking',
      summaryTr:
          'Diyanet uyumlu hassas namaz vakitleri, canlı vakit dilimli Selçuklu analog saati ve günlük 5 vakit eda çizelgesi.',
      summaryEn:
          'Diyanet-accurate prayer times, live sector-highlighted Seljuk analog clock, and daily 5-prayer completion log.',
      stepsTr: [
        'Alt menüden "Namaz Vakitleri" (4. sekme) ekranına gidin; üstteki şehir/ilçe adına dokunarak GPS ile otomatik konum bulun veya 81 il / dünya şehirlerinden seçim yapın.',
        'Vakit kartındaki 8 köşeli Selçuklu yıldızı motifli Analog Namaz Saati üzerinden mevcut vaktin dilimini ve kalan süreyi canlı izleyin.',
        'Gün içinde kıldığınız her vaktin yanındaki onay kutusuna dokunarak (İmsak/Sabah, Öğle, İkindi, Akşam, Yatsı) günlük namaz hedefinizi tamamlayın.',
        '5 vaktin tamamını işaretlediğinizde günlük namaz seriniz (streak) güçlenir ve manevi tebrik kartı paylaşabilirsiniz.',
      ],
      stepsEn: [
        'Open the "Prayer Times" tab (4th tab) and tap the city name at the top to detect GPS location or pick from cities worldwide.',
        'Watch the 8-pointed Seljuk star Analog Prayer Clock dial highlighting the active prayer sector and live countdown.',
        'Check off each daily prayer (Fajr, Dhuhr, Asr, Maghrib, Isha) as you perform it throughout the day.',
        'Completing all 5 daily prayers reinforces your spiritual streak and unlocks daily milestone sharing.',
      ],
      proTipTr:
          'Seyahate çıktığınızda şehir adına dokunup "GPS ile Konumu Güncelle" demeniz hem uygulama içi vakitleri hem de kilit ekranı widget\'larını anında yeni şehre göre ayarlar.',
      proTipEn:
          'When traveling, tapping the city name and refreshing GPS updates both in-app prayer times and all Home/Lock Screen widgets instantaneously.',
      actionLabelTr: 'Namaz Vakitleri\'ni Aç',
      actionLabelEn: 'Open Prayer Times',
      route: '/namaz',
      searchKeywords: ['namaz', 'vakit', 'konum', 'şehir', 'selçuklu', 'analog saat', 'ezan', 'imsak', 'yatsı'],
    ),
    GuideStepItem(
      id: 14,
      categoryId: 'namaz',
      iconEmoji: '🔔',
      iconData: Icons.notifications_active_rounded,
      titleTr: '14. Merkezi Namaz Bildirimleri & Kaza Takip Sorusu',
      titleEn: '14. Central Prayer Notifications & Missed Prayer Prompt',
      summaryTr:
          'Vakit girdiğinde ve vakit çıkmadan önce bildirim alma; "Namazınızı Kıldınız mı?" hatırlatıcısı ile kaza önleme.',
      summaryEn:
          'Receive alerts at prayer entry and before exit, plus the smart "Did you pray?" prompt to prevent missed prayers.',
      stepsTr: [
        'Namaz Vakitleri ekranının sağ üst köşesindeki Zil (🔔) ikonuna (veya Ayarlar > Namaz Bildirimleri\'ne) dokunarak merkezi bildirim panelini açın.',
        'Her vakit için ayrı ayrı "Vakit Girdiğinde Bildir" ve "Vakit Çıkmadan Önce Uyarı" (15, 30 veya 45 dk önce) seçeneklerini ayarlayın.',
        '"Kaza Takip Hatırlatıcısı (Namazınızı Kıldınız mı? 🕌)" özelliğini aktif edin.',
        'Eğer o vakti henüz işaretlemediyseniz vakit çıkmadan önce gelen bildirime dokunarak namazınızı eda edebilir veya unuttuysanız kaza havuzuna kaydedebilirsiniz.',
      ],
      stepsEn: [
        'Tap the Bell (🔔) icon at the top right of the Prayer Times screen (or in Settings) to open the notification sheet.',
        'Configure "At Prayer Time" alerts and "Before Prayer Ends" warnings (15, 30, or 45 mins prior) per prayer.',
        'Enable the "Qada Tracking Reminder (Did you pray? 🕌)" toggle.',
        'If a prayer isn\'t checked off before its window closes, Zikirce gently reminds you so no prayer is accidentally missed.',
      ],
      proTipTr:
          'Paneldeki "Test Bildirimi Gönder" butonuna dokunarak cihazınızın ses ve bildirim izinlerinin sorunsuz çalıştığını anında doğrulayabilirsiniz.',
      proTipEn:
          'Use the "Send Test Notification" button inside the notification sheet to verify your device\'s sound and alert permissions immediately.',
      actionLabelTr: 'Bildirimleri Yönet',
      actionLabelEn: 'Manage Notifications',
      route: '/namaz',
      searchKeywords: ['bildirim', 'ezan sesi', 'uyarı', 'namazınızı kıldınız mı', 'hatırlatıcı', 'vakit çıkmadan'],
    ),
    GuideStepItem(
      id: 15,
      categoryId: 'namaz',
      iconEmoji: '⏳',
      iconData: Icons.explore_rounded,
      titleTr: '15. Kaza Eritme Havuzu & Hassas Kıble Pusulası',
      titleEn: '15. Qada Debt Melting Pool & Precision Qibla Compass',
      summaryTr:
          'Geçmiş kaza namazı borçlarını hesaplama, kıldıkça eritme yüzdesini izleme ve manyetik Kıble Pusulası.',
      summaryEn:
          'Calculate past missed prayers, track your weekly/overall completion percentage, and find Qibla direction.',
      stepsTr: [
        'Namaz Vakitleri ekranında aşağı kaydırarak "Kaza Namazı Havuzu" kartını açın.',
        'Geçmiş kaza borçlarınızı yıl/ay/gün bazında toplu hesaplayın veya Sabah, Öğle, İkindi, Akşam, Yatsı ve Vitir sayılarını elle girin.',
        'Her kaza namazı kıldığınızda "-" butonuna dokunarak borcunuzdan düşün; haftalık eritme grafiğinizi ve genel tamamlanma yüzdesini takip edin.',
        'Aynı ekrandaki "Kıble Pusulası" kartını açarak bulunduğunuz konuma göre Kâbe açısını (derece) ve pusula ibresini canlı görün; ibre Kâbe ile hizalandığında yeşil yanar ve titreşim verir.',
      ],
      stepsEn: [
        'Scroll down on the Prayer Times screen to locate the "Qada Prayer Pool" card.',
        'Calculate past missed prayers by duration or manually set counts for Fajr, Dhuhr, Asr, Maghrib, Isha, and Witr.',
        'Tap "-" each time you pray a make-up prayer to watch your debt melt away with weekly progress analytics.',
        'Open the "Qibla Compass" card to see your exact Kaaba bearing angle; the dial glows emerald and vibrates when aligned with Qibla.',
      ],
      proTipTr:
          'Her farz namazın ardından sadece 1 kaza namazı kılarak yılda 365 günlük (1 yıllık) kaza borcunu kolaylıkla eritebilirsiniz.',
      proTipEn:
          'Praying just 1 Qada prayer after each of the 5 daily prayers melts away 1 full year (365 days) of missed prayers every single year.',
      actionLabelTr: 'Kaza & Kıble\'ye Git',
      actionLabelEn: 'Go to Qada & Qibla',
      route: '/namaz',
      searchKeywords: ['kaza', 'kaza namazı', 'havuz', 'borç', 'vitir', 'kıble', 'pusula', 'kabe'],
    ),
    GuideStepItem(
      id: 16,
      categoryId: 'namaz',
      iconEmoji: '🏛️',
      iconData: Icons.account_balance_rounded,
      titleTr: '16. 32 Farz İlmihal Kütüphanesi',
      titleEn: '16. 32 Fard Fiqh & Catechism Library',
      summaryTr:
          'İmanın, İslam\'ın, Abdestin, Guslün, Teyemmümün ve Namazın farzlarını delilleriyle okuma ve ilerleme takibi.',
      summaryEn:
          'Study the 32 Fards of Faith, Islam, Wudu, Ghusl, Tayammum, and Prayer with clear explanations and read tracking.',
      stepsTr: [
        'Namaz Vakitleri ekranından veya Ayarlar > Fıkıh Kitaplığı menüsünden "32 Farz İlmihal Kütüphanesi" ekranını açın.',
        'İmanın Şartları (6), İslam\'ın Şartları (5), Abdestin Farzları (4), Guslün Farzları (3), Teyemmümün Farzları (2) ve Namazın Farzları (12: Dışından 6, İçinden 6) kategorileri arasında geçiş yapın.',
        'Üstteki arama çubuğuyla merak ettiğiniz fıkhî konuyu (ör. "mesh", "kıraat", "kade-i ahire", "niyet") anında arayın.',
        'Okuduğunuz maddeleri "Okundu" olarak işaretleyerek 32 Farz ilmihal bilginizi %100\'e tamamlayın.',
      ],
      stepsEn: [
        'Open the "32 Fard Fiqh Library" from the Prayer Times screen or Settings > Fiqh Library.',
        'Filter by Pillars of Faith (6), Islam (5), Wudu (4), Ghusl (3), Tayammum (2), and Prayer (12).',
        'Use the instant search bar to look up any ruling or pillar.',
        'Mark items as "Read" to track your catechism mastery up to 100%.',
      ],
      proTipTr:
          'Çocuklarınıza veya aile bireylerine temel dini bilgileri öğretirken 32 Farz ekranındaki ilerleme çubuğunu eğitici bir kontrol listesi olarak kullanabilirsiniz.',
      proTipEn:
          'The 32 Fard progress bar serves as an engaging educational checklist when teaching foundational Islamic knowledge to family members.',
      actionLabelTr: '32 Farz İlmihal\'i Aç',
      actionLabelEn: 'Open 32 Fard Library',
      route: '/fiqh',
      searchKeywords: ['32 farz', 'ilmihal', 'fıkıh', 'abdest', 'gusül', 'teyemmüm', 'iman', 'islam', 'şart'],
    ),
    GuideStepItem(
      id: 17,
      categoryId: 'sistem',
      iconEmoji: '🔥',
      iconData: Icons.local_fire_department_rounded,
      titleTr: '17. Manevi Seri (Streak), Makam Rütbeleri & 40 Okuma Rozetleri',
      titleEn: '17. Spiritual Streak, Spiritual Ranks & 40-Recitation Badges',
      summaryTr:
          'Günlük ibadet zincirini koruma, Elmas ile seri kurtarma, Sâlik\'ten Velî\'ye makamlar ve Yâsîn/Mülk/Vâkıa/Kehf rozetleri.',
      summaryEn:
          'Maintain your daily worship chain, freeze/restore streaks with Diamonds, rise through Spiritual Ranks, and unlock Surah badges.',
      stepsTr: [
        'Alt menünün ilk sekmesi olan "Panel (Bismillah Dashboard)" ekranını açarak günlük zikir, namaz, Kur\'ân ve ezber hedeflerinizin doluluk oranını izleyin.',
        'Her gün ibadet hedefinizi tamamladığınızda "Manevi Seri (🔥)" sayacınız artar ve kazandığınız puanlarla rütbeniz Mübtedi ➔ Sâlik ➔ Ârif ➔ Velî makamlarına yükselir.',
        'Unutulan bir günde seriniz bozulursa Panel\'deki seri kartından "Elmas (💎)" kullanarak serinizi kaldığı yerden kurtarabilirsiniz.',
        'Yâsîn, Mülk (Tebâreke), Vâkıa, Kehf, Fetih, Rahmân ve Amme (Nebe) sûrelerini düzenli okuyarak özel "40 Okuma Manevi Rozetleri"ni açın.',
      ],
      stepsEn: [
        'Open the "Dashboard" (1st tab) to monitor your daily dhikr, prayer, Quran, and Hifz goal rings.',
        'Completing daily worship increments your Spiritual Streak (🔥) and elevates your rank from Mubtadi ➔ Salik ➔ Arif ➔ Wali.',
        'If you miss a day, use earned Diamonds (💎) on the streak card to restore your broken chain.',
        'Unlock special "40-Recitation Badges" by consistently reading Surahs Yasin, Mulk, Waqiah, Kahf, Fath, Rahman, and Naba.',
      ],
      proTipTr:
          'Panel ekranındaki "Hızlı İstatistik" ve "Seri" kartlarının sağ üstündeki paylaşım ikonuna dokunarak haftalık ibadet özetinizi zarif bir kart olarak paylaşabilirsiniz.',
      proTipEn:
          'Tap the share icon on the Dashboard\'s Quick Stats or Streak card to export a weekly spiritual summary card.',
      actionLabelTr: 'Panel\'e Git',
      actionLabelEn: 'Go to Dashboard',
      route: '/',
      searchKeywords: ['panel', 'seri', 'streak', 'elmas', 'makam', 'rütbe', 'salik', 'arif', 'veli', 'rozet', 'yasin', 'mülk', 'vakıa', 'kehf'],
    ),
    GuideStepItem(
      id: 18,
      categoryId: 'sistem',
      iconEmoji: '☁️',
      iconData: Icons.cloud_done_rounded,
      titleTr: '18. Google Drive Bulut Senkronizasyonu & Yerel Yedekleme',
      titleEn: '18. Google Drive Cloud Sync & Local JSON Backup',
      summaryTr:
          'Telefon değiştirseniz bile zikir, seri, hatim ve kaza verilerinizi Google Drive veya yerel dosya ile güvenle koruma.',
      summaryEn:
          'Keep your dhikrs, streaks, Khatms, and Qada logs safe across devices with Google Drive Cloud Sync or local JSON export.',
      stepsTr: [
        'Ayarlar ekranındaki "Bulut Yedekleme & Senkronizasyon" kartından "Google ile Bağlan" butonuna dokunarak kendi Google hesabınızı bağlayın.',
        '"Otomatik Yedekleme" anahtarını açtığınızda verileriniz kendi kişisel Google Drive uygulama klasörünüze şifreli/güvenli şekilde yedeklenir.',
        'Yeni bir cihaza geçtiğinizde aynı Google hesabıyla giriş yapıp "Buluttan Geri Yükle / Eşitle" butonuna dokunarak tüm geçmişinizi saniyeler içinde geri getirin.',
        'Google hesabı kullanmak istemiyorsanız "Yerel Yedek Dışa Aktar (.json)" butonuyla yedek dosyasını telefonunuza kaydedebilir ve istediğiniz zaman "İçe Aktar" ile yükleyebilirsiniz.',
      ],
      stepsEn: [
        'In Settings under "Cloud Backup & Sync", tap "Connect with Google" to link your personal Google account.',
        'Enable "Auto Backup" so your dhikr counts, streaks, Khatms, and Qada logs sync privately to your own Google Drive app folder.',
        'When switching phones, sign in with the same Google account and tap "Restore / Sync from Cloud" to recover everything.',
        'Alternatively, use "Export Local Backup (.json)" and "Import Backup" for offline file-based backups.',
      ],
      proTipTr:
          'Zikirce hiçbir verinizi dış sunuculara göndermez; yedekleriniz yalnızca telefonunuzda ve izin verirseniz kendi şahsi Google Drive alanınızda saklanır.',
      proTipEn:
          'Zikirce never uploads your personal data to third-party servers; backups live strictly on your device and your private Google Drive.',
      actionLabelTr: 'Ayarlar\'a Git',
      actionLabelEn: 'Go to Settings',
      route: '/settings',
      searchKeywords: ['yedek', 'yedekleme', 'bulut', 'google drive', 'senkronizasyon', 'geri yükle', 'json', 'telefon değiştirme'],
    ),
    GuideStepItem(
      id: 19,
      categoryId: 'sistem',
      iconEmoji: '👨‍👩‍👧‍👦',
      iconData: Icons.manage_accounts_rounded,
      titleTr: '19. Çoklu Oturum (Aile Modu) & PIN Kilidi',
      titleEn: '19. Multi-Session (Family Mode) & PIN Lock',
      summaryTr:
          'Aynı cihazda eşiniz, çocuklarınız veya ebeveynleriniz için bağımsız profiller açma ve PIN ile koruma.',
      summaryEn:
          'Create isolated profiles for family members on a single device with optional 4-digit PIN protection.',
      stepsTr: [
        'Ayarlar ekranındaki "Oturum & Profil Yönetimi" kartına dokunarak Oturum Yönetimi sayfasını açın.',
        '"Yeni Oturum Oluştur" butonuyla aile bireyleriniz için isim ve avatar seçerek yeni bir profil açın.',
        'Her profilin zikir sayacı, hatim ilerlemesi, kaza havuzu ve serisi birbirinden tamamen bağımsız (izole) tutulur.',
        'Özel profilinizi korumak isterseniz 4 haneli "PIN Kilidi" belirleyerek oturum geçişlerini güvenli hale getirin.',
      ],
      stepsEn: [
        'Open "Session & Profile Management" from the Settings screen.',
        'Tap "Create New Session" to set up a separate profile with its own name and avatar for a spouse, child, or parent.',
        'Every profile maintains completely isolated dhikr counters, Khatm progress, Qada pools, and streaks.',
        'Optionally set a 4-digit PIN code to lock your personal profile.',
      ],
      proTipTr:
          'Tabletinizi evde ortak kullanıyorsanız Aile Modu sayesinde her aile ferdi kendi hatmini ve zikirlerini karıştırmadan takip edebilir.',
      proTipEn:
          'Family Mode is ideal for shared home tablets so every family member can track their own Khatm and dhikr targets independently.',
      actionLabelTr: 'Oturum Yönetimi\'ni Aç',
      actionLabelEn: 'Open Session Manager',
      route: '/sessions',
      searchKeywords: ['oturum', 'profil', 'aile', 'çoklu', 'pin', 'kilit', 'şifre', 'çocuk'],
    ),
    GuideStepItem(
      id: 20,
      categoryId: 'sistem',
      iconEmoji: '📱',
      iconData: Icons.widgets_rounded,
      titleTr: '20. Ana Ekran / Kilit Ekranı Widget\'ları & Pil İzinleri',
      titleEn: '20. Home / Lock Screen Widgets & Battery Optimization',
      summaryTr:
          '9 farklı iOS/Android widget\'ını (Selçuklu Saati, Vakit Sayacı, Zikir Zinciri) ekleme ve gecikmesiz bildirim ayarı.',
      summaryEn:
          'Add 9 custom iOS/Android widgets (Seljuk Clock, Prayer Countdown, Streak Chain) and configure battery permissions.',
      stepsTr: [
        'Ayarlar > "Ana Ekran Widget\'ları" ekranını açarak 9 farklı widget tasarımını (Selçuklu Analog Saati, Büyük Vakit Tablosu, Mini Vakit Şeridi, Zikir Sayacı, Seri Zinciri, Manevi Kalp, Hicri Takvim) canlı önizleyin.',
        'Telefonunuzun ana ekranında veya iOS Kilit Ekranında boş bir yere basılı tutup "+" (Widget Ekle) menüsünden "Zikirce"yi seçerek istediğiniz aracı ekleyin.',
        'Widget verilerini anında tazelemek için önizleme ekranının sağ üstündeki "Senkronize Et (🔄)" butonunu kullanın.',
        'Android (Xiaomi, Samsung, Huawei, Oppo) cihazlarda namaz bildirimlerinin ve widget\'ların gecikmemesi için Ayarlar\'daki "Pil Kısıtlamasını Kaldır" adımlarını tamamlayın.',
      ],
      stepsEn: [
        'Open Settings > "Home Screen Widgets" to preview all 9 widgets (Seljuk Analog Clock, Prayer Table, Mini Countdown, Dhikr Counter, Streak Chain, Spiritual Heart, Hijri Calendar).',
        'Long-press an empty area on your phone\'s Home Screen or iOS Lock Screen, tap "+", and select "Zikirce" to place any widget.',
        'Tap the "Sync (🔄)" icon in the widget preview screen anytime to force an immediate refresh.',
        'On Android devices (Xiaomi, Samsung, Huawei, Oppo), complete the "Unrestricted Battery" steps in Settings so prayer alerts never get delayed.',
      ],
      proTipTr:
          'iOS 16+ cihazlarda Kilit Ekranı\'na "Dairesel Sıradaki Vakit" ve "Zikir Zinciri" araçlarını ekleyerek telefonun kilidini bile açmadan vakti takip edebilirsiniz.',
      proTipEn:
          'On iOS 16+, add the circular "Next Prayer Countdown" and "Streak Chain" widgets to your Lock Screen to check prayer times at a glance.',
      actionLabelTr: 'Widget\'ları İncele',
      actionLabelEn: 'Explore Widgets',
      route: 'ACTION_WIDGETS_PREVIEW',
      searchKeywords: ['widget', 'ana ekran', 'kilit ekranı', 'ios', 'android', 'pil', 'xiaomi', 'samsung', 'huawei', 'hicri takvim', 'saat'],
    ),
  ];

  static const List<FaqGuideItem> faqItems = [
    FaqGuideItem(
      id: 1,
      questionTr: 'Namaz vakti bildirimleri neden bazen gecikiyor veya gelmiyor?',
      questionEn: 'Why are prayer time notifications sometimes delayed or missing?',
      answerTr:
          'Xiaomi (MIUI/HyperOS), Samsung (One UI), Huawei ve Oppo gibi Android telefonlar, pil tasarrufu için arka plandaki zamanlayıcıları uyutabilir. Çözüm için Ayarlar ekranındaki "Pil Optimizasyonu / Arka Plan İzinleri" kartından Zikirce için "Kısıtlama Yok (Unrestricted)" ve "Otomatik Başlatma" izni verin.',
      answerEn:
          'Android OEMs (Xiaomi, Samsung, Huawei, Oppo) often throttle background timers to save battery. Grant "Unrestricted Battery Usage" and "Autostart" permissions via the Battery Optimization guide in Settings.',
      actionLabelTr: 'Pil İzinlerini Kontrol Et',
      actionLabelEn: 'Check Battery Permissions',
      actionKey: 'battery',
      icon: Icons.battery_charging_full_rounded,
    ),
    FaqGuideItem(
      id: 2,
      questionTr: 'Sesli Kur\'ân / Mukabele okurken kelime takibi nasıl Ok ile Takip yapılır?',
      questionEn: 'How do I switch between Word Highlighting and the Crescent Arrow Pointer?',
      answerTr:
          'Mushaf ekranında sağ üstteki "Aa" (Görünüm Ayarları) çekmecesini açın veya Ayarlar > Kur\'ân-ı Kerîm bölümüne gidin. Buradan "Kelime İşaretleme (Vurgulu)" ile satır yüksekliğini hiç zıplatmayan "Ok ile Takip (İşaretçi)" arasında tek dokunuşla geçiş yapabilirsiniz.',
      answerEn:
          'Open the "Aa" typography drawer at the top right of the Mushaf screen or go to Settings > Quran. You can toggle between "Word Highlighting" and the zero-layout-shift "Arrow Pointer" in one tap.',
      actionLabelTr: 'Mushaf\'ta Gör',
      actionLabelEn: 'Open Mushaf',
      actionKey: 'mushaf',
      icon: Icons.ads_click_rounded,
    ),
    FaqGuideItem(
      id: 3,
      questionTr: 'Telefonumu değiştirdiğimde zikirlerim, serim ve hatimlerim silinir mi?',
      questionEn: 'Will I lose my dhikrs, streaks, and Khatms when I get a new phone?',
      answerTr:
          'Hayır! Ayarlar ekranından Google Drive Bulut Yedekleme\'yi bağlayıp yedek aldığınızda veya "Yerel Yedek Dışa Aktar (.json)" ile yedek dosyanızı kaydettiğinizde, yeni telefonunuzda tek dokunuşla tüm zikir, seri, hatim ve kaza verilerinizi eksiksiz geri yükleyebilirsiniz.',
      answerEn:
          'No! Connect Google Drive Cloud Sync in Settings or export a local ".json" backup file. On your new phone, sign in or import the file to restore 100% of your progress.',
      actionLabelTr: 'Yedekleme Ayarlarına Git',
      actionLabelEn: 'Go to Backup Settings',
      actionKey: 'settings',
      icon: Icons.cloud_sync_rounded,
    ),
    FaqGuideItem(
      id: 4,
      questionTr: 'Kur\'ân seslerini ve 23 eserlik Külliyat kitaplarını internetsiz kullanabilir miyim?',
      questionEn: 'Can I use Quran audio and the 23-volume Corpus offline without internet?',
      answerTr:
          'Evet! Ayarlar > "Kur\'ân Ses Yöneticisi" bölümünden istediğiniz cüzlerin veya sûrelerin ses dosyalarını önceden indirebilirsiniz. Külliyat kitapları (Kütüb-i Sitte, Risale-i Nur) ve 5 Klasik Tefsir ise ilk açılışta cihazınıza kaydedilir ve sonrasında tamamen internetsiz çalışır.',
      answerEn:
          'Yes! Download Juz or Surah audio packs ahead of time in Settings > Quran Audio Manager. Any Corpus book or Classical Tafsir volume opened once is cached locally for 100% offline reading.',
      actionLabelTr: 'Kur\'ân & Külliyat\'ı Aç',
      actionLabelEn: 'Open Quran & Corpus',
      actionKey: 'kuran',
      icon: Icons.download_for_offline_rounded,
    ),
    FaqGuideItem(
      id: 5,
      questionTr: 'Ana ekran ve kilit ekranı widget\'ları güncellenmiyorsa ne yapmalıyım?',
      questionEn: 'What should I do if Home Screen or Lock Screen widgets stop updating?',
      answerTr:
          'Ayarlar > Ana Ekran Widget\'ları sayfasına gidip sağ üstteki "Senkronize Et (🔄)" butonuna dokunun. Ayrıca cihazınızda Zikirce için arka plan yenileme / pil izninin açık olduğundan emin olun.',
      answerEn:
          'Open Settings > Home Screen Widgets and tap the top-right "Sync (🔄)" button. Also ensure Background App Refresh / Unrestricted Battery is enabled for Zikirce.',
      actionLabelTr: 'Widget Önizleme & Senkron',
      actionLabelEn: 'Widget Preview & Sync',
      actionKey: 'widgets',
      icon: Icons.widgets_rounded,
    ),
  ];
}
