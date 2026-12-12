import 'hasibu_user_guide_models.dart';

/// Yönetim, Ayarlar alt sayfaları ve Giriş ekranı kullanım kılavuzu kayıtları.
///
/// İleride YouTube videosu eklendiğinde ilgili kaydın `youtubeVideos` listesine
/// `HasibuGuideVideoLink` eklemeniz yeterlidir.
const List<HasibuUserGuideSection> hasibuSettingsGuideSections =
    <HasibuUserGuideSection>[
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.employeesMgmt,
    category: HasibuGuideCategory.management,
    title: 'Personel & Bölüm',
    shortSummary:
        'Personel kartlarını, bölümleri, toplu CSV aktarımını ve özlük evraklarını yönetin.',
    whatIsHere: <String>[
      'Türkçe uyumlu arama kutusu ve Tümü / Aktif / İşten Ayrılan durum filtreleri.',
      'Yeni Personel Ekle, Yeni Bölüm Ekle, Toplu CSV Aktar ve Listeyi Yazdır aksiyonları.',
      'Çoklu seçim modu (Tümünü Seç / Temizle) ile toplu şube ve vardiya atama.',
      'KVKK uyumlu T.C./IBAN maskeleme, dijital özlük evrakları ve işten ayrılanı yeniden aktif etme.',
    ],
    purpose:
        'Şirket organizasyon şemasını, departmanları, personel sicil/kart numaralarını ve özlük dosyalarını merkezi olarak yönetmek için kullanılır.',
    howToUseSteps: <String>[
      'Tekil kayıt için Yeni Personel Ekle butonunu kullanın; çok sayıda çalışan için Toplu CSV Aktar ile şablon yükleyin.',
      'Departman yapısını kurmak için Yeni Bölüm Ekle seçeneğini kullanın.',
      'Bir personelin kartına dokunarak vardiya, şube, maaş/PIN veya özlük belgelerini güncelleyin.',
      'Birden fazla personeli seçip toplu şube veya vardiya ataması yapabilirsiniz.',
    ],
    tips: <String>[
      'Yüz okutma terminaliyle eşleşmesi için personelin Kart No bilgisinin cihazdaki ID ile aynı olmasına dikkat edin.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.shiftsSettings,
    category: HasibuGuideCategory.management,
    title: 'Mesai & Vardiya',
    shortSummary:
        'Vardiya şablonları, geç kalma toleransları, tarih bazlı rotasyon ve resmi tatilleri tanımlayın.',
    whatIsHere: <String>[
      'Vardiya şablonları listesi (Yeni Vardiya, Düzenle, mesai başlangıç/bitiş saatleri ve tolerans).',
      'Tarih bazlı Vardiya Rotasyonu ekleme ve rotasyon takvimi yönetimi.',
      'TR Resmi Tatilleri Yükle, Yeni Tatil Ekle ve Yarım Gün (Arefe) tanımları.',
    ],
    purpose:
        'Geç kalma, erken çıkış, gece çalışması ve resmi tatil/bayram mesaisi hesaplamalarının şirketin çalışma düzenine göre doğru çalışmasını sağlamak için kullanılır.',
    howToUseSteps: <String>[
      'Yeni Vardiya ile mesai saatlerini ve geç kalma tolerans dakikasını belirleyin.',
      'Dönüşümlü çalışan ekipler için Yeni Vardiya Rotasyonu Ekle ile tarih aralığına vardiya atayın.',
      'TR Resmi Tatilleri Yükle butonuna basarak yılın resmi ve dini tatillerini tek tıkla ekleyin.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.companyBranches,
    category: HasibuGuideCategory.management,
    title: 'Ayarlar (Şirket, Şube & Cihazlar)',
    shortSummary:
        'Hasibu sistem ayarlarının 6 ana kategorisini içeren merkezi yönetim ekranı.',
    whatIsHere: <String>[
      'Görünüm & Tema: 7 hazır renk paleti ve Sistem teması seçimi.',
      'Kurumsal Kimlik & Senkronizasyon: Şirket adı, logo ve otomatik veri çekim sıklığı.',
      'Güvenlik & Erişim: Yönetici parolası, PIN politikası ve çoklu kullanıcı yetkileri.',
      'Bulut Yedekleme & Google Drive, Şubeler & PDKS Terminalleri, Uygulama & Sürüm Bilgisi.',
    ],
    purpose:
        'Kurulumdan günlük operasyon ayarlarına kadar tüm sistem yapılandırmasına sade, gruplandırılmış menü üzerinden ulaşmak için kullanılır.',
    howToUseSteps: <String>[
      'İlk kurulumda sırasıyla Kurumsal Kimlik, Şubeler & PDKS Terminalleri ve Güvenlik bölümlerini tamamlayın.',
      'Düzenli yedekleme için Bulut Yedekleme & Google Drive ayarını bağlayın.',
      'Her detay sayfasının sağ üstündeki (i) simgesinden o ayar grubunun ayrıntılı rehberine ulaşabilirsiniz.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsAppearance,
    category: HasibuGuideCategory.management,
    title: 'Görünüm & Tema',
    shortSummary:
        'Açık ve koyu tema kartelasından çalışma ortamınıza en uygun görünümü seçin.',
    whatIsHere: <String>[
      '4 açık tema seçeneği: Beyaz, Mint, Parşöment ve Saman Kağıdı.',
      '3 koyu tema seçeneği: Antrasit, Uzay Gri ve OLED Siyahı.',
      'Cihazın işletim sistemi temasına otomatik uyum sağlayan Sistem seçeneği.',
    ],
    purpose:
        'Göz yorgunluğunu azaltmak ve farklı ışık koşullarında ekran okunabilirliğini artırmak için arayüz renk paletini kişiselleştirmeyi sağlar.',
    howToUseSteps: <String>[
      'Açık, koyu veya Sistem seçeneklerinden dilediğiniz tema kartına dokunun.',
      'Değişiklik tüm ekranlara anında uygulanır ve tercih olarak kaydedilir.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsCompany,
    category: HasibuGuideCategory.management,
    title: 'Kurumsal Kimlik & Senkronizasyon',
    shortSummary:
        'İşletme adını, şirket logosunu ve terminal otomatik veri çekim sıklığını ayarlayın.',
    whatIsHere: <String>[
      'İşletme adı düzenleme alanı (üst çubuk, giriş ekranı ve A4 rapor başlıklarında görünür).',
      'Dosyadan PNG/JPG/WEBP/GIF/BMP şirket logosu yükleme, önizleme ve kaldırma.',
      'Otomatik terminal veri çekim anahtarı ve dakika cinsinden çekim aralığı.',
    ],
    purpose:
        'Uygulamayı kendi kurum kimliğinizle markalamak ve PDKS cihazlarından verilerin arka planda düzenli çekilmesini sağlamak için kullanılır.',
    howToUseSteps: <String>[
      'İşletme adını yazın ve dosyadan şirket logonuzu seçip önizlemeyi kontrol edin.',
      'Otomatik çekimi aktif edip kaç dakikada bir terminal taraması yapılacağını belirleyin.',
      'Ayarları kaydettiğinizde yeni ad ve logo tüm çıktı ve ekranlara yansır.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsSecurity,
    category: HasibuGuideCategory.management,
    title: 'Güvenlik & Erişim',
    shortSummary:
        'Yönetici hesabı, personel varsayılan PIN kalkanı ve çoklu kullanıcı yetkilerini yönetin.',
    whatIsHere: <String>[
      'Ana yönetici kullanıcı adı ve parola güncelleme alanı.',
      'Kişisel şifreli hesaplarda varsayılan personel PIN ve güvenlik politikaları.',
      'Çoklu Kullanıcı Yönetimi: Tam Yönetici, İK & PDKS Yöneticisi ve Şube Sorumlusu rolleri.',
      'Şube Sorumlusu için çoklu şube kapsamı ve "Merkez Hariç Tümü" hızlı seçimi.',
    ],
    purpose:
        'Yetkisiz veri erişimini engellemek, her kullanıcıya yalnızca sorumlu olduğu şubeleri ve modülleri açmak için kullanılır.',
    howToUseSteps: <String>[
      'Güvenliğiniz için varsayılan yönetici parolasını mutlaka güçlü bir şifreyle değiştirin.',
      'Yeni yönetici veya şube sorumlusu eklerken rolünü ve erişebileceği şubeleri seçin.',
      'Şube sorumlularının yalnızca kendi şubelerini gördüğünden emin olmak için şube kapsamını daraltın.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsCloud,
    category: HasibuGuideCategory.management,
    title: 'Bulut Yedekleme & Google Drive',
    shortSummary:
        'Şirket veritabanını şifreli olarak Google Drive hesabınıza yedekleyin ve cihazlar arası eşitleyin.',
    whatIsHere: <String>[
      'Google OAuth 2.0 oturumu açma, Doğrula & Kaydet ve bağlı Gmail hesabı göstergesi.',
      'AES-256-GCM uçtan uca şifreleme anahtarı yönetimi ve anahtar kopyalama/doğrulama.',
      'Kayıpsız Birleştir veya Tam Geri Yükle (Üzerine Yaz) seçenekleriyle buluttan veri indirme.',
      'Açılışta ve belirlenen kontrol sıklığında (1–1440 dk / Özel) buluttaki güncel yedeği otomatik çekme.',
      'Şube kutusu (branch inbox) ve çift yönlü şube komut kuyruğu (branch commands) senkronizasyonu.',
      'Uzaktan komut kuyruğuyla yerel ağda olmadan şube terminallerine Saat Eşitle, Kadro Gönder ve Sağlık Kontrolü gönderme.',
    ],
    purpose:
        'Bilgisayar veya telefon değişiminde veri kaybını önlemek, merkez ve şube cihazları arasında şifreli ve güvenli veri senkronizasyonu kurmak için kullanılır.',
    howToUseSteps: <String>[
      'Google hesabınızı bağlayıp Doğrula & Kaydet ile Drive erişimini onaylayın.',
      'Şifreleme anahtarınızı güvenli bir yerde yedekleyin; başka cihazda açarken aynı anahtar gerekecektir.',
      'Merkezde Buluta Yedekle, diğer cihazlarda ise Buluttan Yükle ile verileri senkronize edin.',
      'Otomatik Senkronizasyon anahtarını açtığınızda hemen yanında çıkan kontrol sıklığı menüsünden 1–1440 dk arası veya özel bir süre belirleyin; açılışta güncel yedek otomatik çekilir.',
    ],
    tips: <String>[
      'Farklı bir Google hesabına geçerseniz yerel veriler yeni hesapla karışmaması için otomatik izole edilir.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsBranches,
    category: HasibuGuideCategory.management,
    title: 'Şubeler & PDKS Terminalleri',
    shortSummary:
        'Şubeleri, GPS konum/yarıçap sınırlarını ve yüz okutma cihaz IP/port ayarlarını tanımlayın.',
    whatIsHere: <String>[
      'Kayıtlı şubeler listesi, yeni şube ekleme ve şube başına çoklu (1-N) terminal yönetimi.',
      'Her şube için GPS enlem/boylam ve izin verilen metre yarıçapı ayarı.',
      'Protokol seçimi (ZKTeco / Tenfei TCP, ADMS / HTTP PUSH, Tablet Kiosk) ve cihaz kapasite sağlık çubuğu.',
    ],
    purpose:
        'Her şubenin hem fiziksel yüz okutma cihazıyla hem de mobil GPS yoklama sınırlarıyla doğru eşleştirilmesi için kullanılır.',
    howToUseSteps: <String>[
      'Yeni Şube Ekle ile şube adını ve GPS konum bilgilerini girin.',
      'Şubede yüz okutma cihazı varsa IP ve port bilgilerini kaydedip bağlantı testi yapın.',
      'Değişikliklerden sonra Yüz Okutma Terminali sayfasından cihazla veri çekimini test edin.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.settingsAbout,
    category: HasibuGuideCategory.management,
    title: 'Uygulama & Sürüm Bilgisi',
    shortSummary:
        'Kurulu Hasibu sürümünü görün, Sürüm Notlarını inceleyin ve Kullanım Kılavuzuna erişin.',
    whatIsHere: <String>[
      'Aktif uygulama sürüm numarası ve yapı (Build) bilgisi.',
      'Reklamsız ücretsiz çekirdek PDKS bilgisi ve isteğe bağlı uzaktan kurulum / SLA destek kanalları.',
      'Tüm sayfaların adım adım anlatıldığı Hasibu Kullanım Kılavuzu kartı.',
      'Kronolojik Sürüm Notları & Yenilikler özeti ve tam geçmiş sayfası.',
    ],
    purpose:
        'Uygulamanın güncel sürümünü doğrulamak, yeni eklenen özellikleri öğrenmek ve kapsamlı kullanım kılavuzuna tek yerden ulaşmak için kullanılır.',
    howToUseSteps: <String>[
      'Sayfa bazlı tüm rehberleri incelemek için Kılavuzu Aç butonuna dokunun.',
      'Son güncellemeleri ve sürüm geçmişini görmek için Sürüm Notlarını Gör butonunu kullanın.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.login,
    category: HasibuGuideCategory.general,
    title: 'Oturum Açma & Hesap Güvenliği',
    shortSummary:
        'Kullanıcı adı veya kart numarasıyla güvenli giriş, şifre kurtarma ve bulut oturumu.',
    whatIsHere: <String>[
      'Yönetici, şube sorumlusu ve personel hesaplarını otomatik algılayan tekil giriş formu.',
      'Kullanıcı adını hatırla seçeneği ve Şifremi Unuttum (e-posta doğrulama kodu) kurtarma akışı.',
      'Üst çubukta Google Bulut Oturumu durumu ikonu, Tema seçici ve Sürüm Notları bağlantısı.',
    ],
    purpose:
        'Her kullanıcının kendi yetkisine uygun modüllere güvenle giriş yapmasını ve ilk kurulumda yönetici şifresinin güvenceye alınmasını sağlamak için kullanılır.',
    howToUseSteps: <String>[
      'Kullanıcı adınızı (veya personel kart numaranızı) ve parolanızı girip Giriş Yap butonuna basın.',
      'İlk kurulumda sistem sizden yönetici parolasını güncellemenizi, işletme adı ve logosunu belirlemenizi isteyecektir.',
      'Başka bir cihazdaki şirket verisini açacaksanız önce sağ üstteki Bulut ikonundan Google hesabınızı bağlayın.',
    ],
  ),
];
