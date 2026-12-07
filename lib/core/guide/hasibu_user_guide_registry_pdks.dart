import 'hasibu_user_guide_models.dart';

/// Personel & PDKS ve Personel Portalı sayfalarının kullanım kılavuzu kayıtları.
///
/// Yeni bir YouTube eğitim videosu eklendiğinde ilgili kaydın `youtubeVideos`
/// listesine `HasibuGuideVideoLink(title: '...', url: 'https://youtu.be/...')`
/// eklemeniz yeterlidir.
const List<HasibuUserGuideSection> hasibuPdksGuideSections =
    <HasibuUserGuideSection>[
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.livePdks,
    category: HasibuGuideCategory.pdks,
    title: 'Canlı Yoklama',
    shortSummary:
        'Günlük personel giriş-çıkış durumlarını anlık izleyin, filtreleyin ve yazdırın.',
    whatIsHere: <String>[
      'Seçili tarihe ait anlık özet sayaçları (Gelen, Geç Kalan, İzinli/Raporlu, Gelmeyen ve Toplam).',
      'Türkçe karakter (İ/I/ı/ğ/ü/ş/ö/ç) uyumlu arama kutusu, Şube, Bölüm ve Durum filtre çipleri.',
      'Personel bazlı giriş/çıkış saatleri, vardiya bilgisi ve tek dokunuşla manuel hareket ekleme.',
      'Yoklama Listesini Yazdır (A4) ve bekleyen İK uyum uyarılarına hızlı geçiş kısayolları.',
    ],
    purpose:
        'İşletmedeki günlük mesai devamlılığını tek bakışta kontrol etmek, geç gelen veya henüz giriş yapmamış personeli anında tespit etmek için kullanılır.',
    howToUseSteps: <String>[
      'Üst kısımdaki tarih seçiciden incelemek istediğiniz günü seçin.',
      'Şube, bölüm veya durum filtrelerini kullanın; gerekirse arama kutusuna ad ya da kart no yazın.',
      'Bir personele tıklayarak giriş/çıkış hareketi ekleyin veya özlük geçmişini açın.',
      'Günlük listeyi arşivlemek veya paylaşmak için sağ üstteki Yazdır butonuna basın.',
    ],
    tips: <String>[
      'Arama kutusunu temizlemek için sağındaki X simgesine basabilirsiniz.',
      'Şube sorumlusu hesapları yalnızca yetkili oldukları şubelerin personelini görür.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.attendanceReport,
    category: HasibuGuideCategory.pdks,
    title: 'Devam / Devamsızlık Raporu',
    shortSummary:
        'Seçili tarih aralığında devam, gecikme, erken çıkış ve devamsızlık analizini alın.',
    whatIsHere: <String>[
      'Başlangıç-bitiş tarih seçicileri ve hızlı dönem kısayolları.',
      'Şube, Bölüm ve Personel bazlı çoklu filtreleme ile çalışma durumu seçimi.',
      'Personel bazında çalışma günü, geç kalma dakikası, eksik gün ve devamsızlık özeti.',
      'CSV Önizleme / Kopyala / Dosyaya Kaydet ve A4 Yazdırma araçları.',
    ],
    purpose:
        'Haftalık veya aylık dönemlerde kimin düzenli devam ettiğini, kimin geç kaldığını veya devamsızlık yaptığını sayısal olarak raporlamak için kullanılır.',
    howToUseSteps: <String>[
      'Tarih aralığını seçin veya hazır dönem kısayollarından birine dokunun.',
      'Şube, bölüm ya da belirli bir personel seçerek raporu daraltın.',
      'Tablodaki satırlardan gecikme, izin ve devamsızlık toplamlarını inceleyin.',
      'Veriyi dışa aktarmak için CSV veya Yazdır butonlarını kullanın.',
    ],
    tips: <String>[
      'CSV çıktısını doğrudan panoya kopyalayabilir veya dosya olarak kaydedebilirsiniz.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.monthlyPuantaj,
    category: HasibuGuideCategory.pdks,
    title: 'Aylık Puantaj Cetveli',
    shortSummary:
        '4857 sayılı İş Kanunu uyumlu aylık puantaj matrisi, fazla mesai ve imzalı fiş üretimi.',
    whatIsHere: <String>[
      'Önceki / Sonraki Ay gezgini ve şube bazlı filtreleme.',
      'Ayın her günü için renkli puantaj kodları (Normal Mesai, HT: Hafta Tatili, BM: Bayram Mesaisi, Arefe yarım gün, İzin/Rapor).',
      '4857 uyumu kapsamında gece 7,5 saat ve haftalık 45 saat aşımı uyarı göstergeleri.',
      'Aylık CSV Aktar ve personel bazlı İmzalı Puantaj Fişi Yazdır butonları.',
    ],
    purpose:
        'Maaş ve bordro öncesi ay sonu puantaj hesabını hatasız çıkarmak, resmi tatil ve hafta tatili çalışmalarını belgelemek için kullanılır.',
    howToUseSteps: <String>[
      'Üstteki ay oklarıyla puantajını görmek istediğiniz ayı ve yılı seçin.',
      'İsteğe bağlı olarak şube filtresiyle yalnızca belirli bir şubeyi listeleyin.',
      'Hücrelerdeki kodları ve uyarı rozetlerini kontrol ederek eksik hareketleri tespit edin.',
      'Ay sonu teslimi için Aylık CSV Aktar veya satır sonundaki İmzalı Puantaj Fişi Yazdır seçeneğini kullanın.',
    ],
    tips: <String>[
      'Eksik gün varsa önce Hareket Düzeltme veya İzin & Raporlar ekranından tamamlayıp cetveli kontrol edin.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.leavesReports,
    category: HasibuGuideCategory.pdks,
    title: 'İzin & Raporlar',
    shortSummary:
        'Yıllık izin, mazeret, sağlık raporu ve saatlik izinleri tanımlayın ve takip edin.',
    whatIsHere: <String>[
      'Aramalı ve şube filtreli Personel Rehberi (masaüstünde yan panel, mobilde seçici).',
      'İzin türü seçimi (Yıllık, Rapor, Mazeret, Ücretsiz vb.) ve Tam Gün / Yarım Gün / Saatlik modu.',
      'Başlangıç-bitiş takvim seçicisi ile 1 Gün / 3 Gün / 7 Gün hızlı süre kısayolları.',
      'Seçili personelin kayıtlı izin ve rapor geçmişi ile kayıt silme imkanı.',
    ],
    purpose:
        'Personelin izinli veya raporlu olduğu günlerin puantajda devamsızlık olarak sayılmasını önlemek ve resmi izin arşivini tutmak için kullanılır.',
    howToUseSteps: <String>[
      'Rehberden izin veya rapor tanımlayacağınız personeli seçin.',
      'İzin türünü ve kapsamını (Tam Gün, Yarım Gün veya Saatlik) belirleyin.',
      'Takvimden tarih aralığını ya da hızlı gün kısayollarını seçip açıklama girin.',
      'İzin / Rapor Kaydet butonuna basarak puantaja otomatik işlenmesini sağlayın.',
    ],
    tips: <String>[
      'Yarım gün (0.5 gün) ve saatlik izinler aylık puantaj hesaplamasına otomatik yansır.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.attendanceCorrection,
    category: HasibuGuideCategory.pdks,
    title: 'Hareket Düzeltme',
    shortSummary:
        'Unutulan kart/yüz okutmaları veya hatalı giriş-çıkış saatlerini tekli veya toplu düzeltin.',
    whatIsHere: <String>[
      'Tarih seçici ve Tarihi Yükle yenileme butonu.',
      'Aktif, İşten Ayrılan, Tümü ve yalnızca "Hareketi Olmayanlar" filtreleri.',
      'Çoklu personel seçimi (Listeyi Seç / Seçimi Temizle) ve toplu işlem desteği.',
      'İşe Giriş veya İşten Çıkış saati ekleme, mevcut kaydı güncelleme ya da silme formu.',
    ],
    purpose:
        'Cihazda okutulması unutulan, elektrik/internet kesintisinde aksayan veya yanlış basılan giriş-çıkış saatlerini yetkili kontrolünde düzeltmek için kullanılır.',
    howToUseSteps: <String>[
      'Düzeltme yapacağınız tarihi seçip Tarihi Yükle butonuna dokunun.',
      'Gerekirse "Hareketi Olmayanlar" filtresini açarak sadece kaydı eksik personeli görün.',
      'Tek bir personeli veya toplu işlem için birden fazla personeli işaretleyin.',
      'İşe Giriş / İşten Çıkış tipini ve saati belirleyip Kaydet butonuna basın.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.hrRequests,
    category: HasibuGuideCategory.pdks,
    title: 'İK Talepleri & Uyum',
    shortSummary:
        'Personelden gelen izin/düzeltme taleplerini yönetin ve kritik PDKS uyum uyarılarını çözün.',
    whatIsHere: <String>[
      'Bekleyen, onaylanan ve reddedilen personel İK talepleri listesi.',
      'Tümü / Kritik filtreli Proaktif Uyum Uyarıları (eksik çıkış, fazla mesai, evrak eksiği vb.).',
      'Seçili personel için Özlük & Geçmiş, Evraklar, Giriş/Çıkış Ekle-Düzelt ve İzin/Rapor Ata kısayolları.',
      'Yönetici adına Yeni İK Talebi oluşturma butonu.',
    ],
    purpose:
        'Personel portalından gelen talepleri tek merkezde onaylayıp reddetmek ve mevzuata veya vardiya kurallarına aykırı durumları büyümeden çözmek için kullanılır.',
    howToUseSteps: <String>[
      'Bekleyen talepleri inceleyip onay veya red işlemi uygulayın.',
      'Proaktif uyarılar bölümünde "Kritik" sekmesini açarak acil aksiyon gerektiren personeli görün.',
      'İlgili personelin kartındaki hızlı aksiyon butonlarıyla evrak, izin veya saat düzeltmesini anında tamamlayın.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.faceTerminals,
    category: HasibuGuideCategory.pdks,
    title: 'Yüz Okutma Terminali',
    shortSummary:
        'Çoklu Tenfei/ZKTeco terminallerinden veri çekin, cihaz sağlığını izleyin ve uzaktan komut gönderin.',
    whatIsHere: <String>[
      'Şube başına 1-N çoklu terminal yönetimi (Ana Kapı, Yemekhane, Ek Bina) ve protokol seçimi.',
      'Cihaz hafıza ve kapasite sağlık göstergesi (%85 üzeri dolulukta otomatik kapasite uyarısı).',
      'Yerel ve uzaktan (çift yönlü şifreli Google Drive komut kuyruğu) Saat Eşitle, Kadro Gönder ve Güvenli Log Temizle araçları.',
      'Gece vardiyası çapraz gün çıkışı ve günde 4+ okutma (öğle molası) otomatik yön ayrımı.',
    ],
    purpose:
        'Şubelerdeki tüm fiziksel yüz okutma veya kartlı geçiş cihazlarıyla Hasibu arasındaki personel listesi, cihaz saati, kapasite sağlığı ve yoklama kayıtlarını tek merkezden yönetmek için kullanılır.',
    howToUseSteps: <String>[
      'Önce Bağlantı Kontrolü ile cihazın ağ erişimini veya sağlık durumunu doğrulayın.',
      'Birden fazla cihaz varsa şube satırındaki Terminaller & Sağlık butonundan tüm cihazları ekleyin.',
      'Cihaz saati kaymışsa veya uzaktaki şubeye kadro gönderecekseniz Saat Eşitle / Uzaktan Komut butonlarını kullanın.',
      'Cihaz hafızası %85 üzerine çıktığında önce Veri Çek + Buluta Yedekle yapıp ardından Güvenli Log Temizle ile hafızayı boşaltın.',
    ],
    tips: <String>[
      'Uzak şubede Windows köprüsü (HasibuBranchBridge) kuruluysa aynı yerel ağda olmasanız bile şifreli Drive komut kuyruğuyla saat ve kadro güncelleyebilirsiniz.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.kioskMode,
    category: HasibuGuideCategory.pdks,
    title: 'Kiosk Yoklama & Biyometrik Mod',
    shortSummary:
        'Harici cihaz gerektirmeden tablet veya masaüstünden Kart/PIN yoklama ve KVKK korumalı yüz şablonu yönetimi.',
    whatIsHere: <String>[
      'Şube seçici, canlı dijital saat ve tek dokunuşla Giriş / Çıkış Kiosk yoklama terminali.',
      'Kart No + Kişisel PIN doğrulaması ile HMAC-SHA256 bütünlük imzalı anlık devam kaydı.',
      'KVKK Biyometrik Açık Rıza kalkanı: rıza belgesi olmayan personel için yüz şablonu kaydını engeller.',
      'AES-256-GCM şifreli yüz vektörü (embedding) kasası, canlılık adımı testi ve tek tıkla KVKK şablon imhası.',
    ],
    purpose:
        'Fiziksel yüz okutma terminali bulunmayan küçük şubelerde, ofislerde veya saha noktalarında ek donanım maliyeti olmadan güvenli yoklama almak için kullanılır.',
    howToUseSteps: <String>[
      'Kiosk ekranının üst kısmından yoklama alınacak şubeyi seçin.',
      'Personel Kart No ve PIN bilgisini girip Giriş Yap veya Çıkış Yap butonuna dokunun.',
      'Biyometrik şablon yönetimi için personelin Dijital Özlük dosyasında KVKK Biyometrik Açık Rıza evrakının yüklü olduğundan emin olun.',
      'Personel ayrıldığında veya rızasını geri çektiğinde Tek Tıkla Şablonu İmha Et butonuyla vektörü kalıcı olarak silin.',
    ],
    tips: <String>[
      'Hasibu ham yüz fotoğrafı saklamaz; yalnızca geri döndürülemez matematiksel vektör AES-256-GCM ile şifrelenerek cihazınızda tutulur.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.branchQrGps,
    category: HasibuGuideCategory.pdks,
    title: 'Şube GPS Yoklama',
    shortSummary:
        'Personelin yetkili olduğu şube konumu içinde GPS doğrulamasıyla giriş-çıkış yapmasını sağlar.',
    whatIsHere: <String>[
      'Yetkili şube seçici ve tanımlı konum/yarıçap doğrulama bilgisi.',
      'Sahte konum (Mock GPS) korumalı anlık koordinat kontrolü.',
      'Giriş Yap ve Çıkış Yap butonları ile son işlem geri bildirimi.',
    ],
    purpose:
        'Fiziksel yüz okutma cihazı olmayan sahalarda veya mobil çalışanlarda personelin yalnızca şube yarıçapı içindeyken güvenli yoklama vermesini sağlamak için kullanılır.',
    howToUseSteps: <String>[
      'Cihazınızın konum (GPS) izninin açık olduğundan emin olun.',
      'Yoklama vereceğiniz yetkili şubeyi seçin.',
      'Mesai başlangıcında Giriş Yap, bitişinde Çıkış Yap butonuna dokunun.',
    ],
  ),
  HasibuUserGuideSection(
    id: HasibuGuideTopicId.employeePortal,
    category: HasibuGuideCategory.portal,
    title: 'Personel Portalı',
    shortSummary:
        'Çalışanların kendi puantajını, giriş-çıkışlarını, özlük evraklarını ve İK taleplerini yönettiği alan.',
    whatIsHere: <String>[
      'Kişisel aylık puantaj özeti ve son giriş-çıkış hareket listesi.',
      'Hızlı aksiyonlar: İzin Talebi, Hareket Düzeltme, Yeni İK Talebi Oluştur.',
      'Giriş-Çıkış Geçmişi, Özlük & Evraklar görüntüleme/yükleme ve Bilgilerimi Yazdır.',
      'Yönetici oturumlarında personeller arası hızlı geçiş (Önceki / Sonraki Personel) ve arama.',
    ],
    purpose:
        'Her çalışanın kendi devam durumunu şeffaf biçimde takip etmesi, eksik evraklarını yüklemesi ve İK departmanına dijital talep iletmesi için kullanılır.',
    howToUseSteps: <String>[
      'Üst karttan güncel aylık puantaj ve devam özetinizi kontrol edin.',
      'İzin almak veya unutulan bir hareketi bildirmek için hızlı talep butonlarını kullanın.',
      'Özlük & Evraklar bölümünden eksik belgelerinizi yükleyip durumunu takip edin.',
      'Gerekirse Bilgilerimi Yazdır ile özlük ve devam özetinizi çıktı alın.',
    ],
  ),
];
