# 🏛️ Lügat: Kadim Yerleşke & Bahçe İnşası Tasarım Dokümanı (GDD v3.0)

Bu doküman, Lügat oyununun Kelime Bulmacası mekaniği ile tam entegre çalışan **Modüler 3D Bahçe & Kadim Yerleşke İnşası** mimarisini, teknik altyapısını, ekonomi dengesini, işçi havuzunu, eskime/bakım mekaniklerini ve çevrimdışı ilerleme sistemini tanımlar.

---

## 🎯 1. Ana Vizyon & Temel Felsefe
* **Oyun Adı:** Lügat: Kadim Yerleşke & Bahçe İnşası (Ancient Settlement & Botanical Garden)
* **Misyon:** Oyuncunun çözdüğü her kelime ve kazandığı kadim bilgiyle antik bir vadiyi çölleşmeden kurtarıp, yemyeşil asırlık bahçeler ve görkemli kütüphanelerle donatılmış canlı bir medeniyet inşa etmesini sağlamak.
* **Görsel & Atmosfer Stili:** Canlı, pastoral, derinlik hissi yüksek izometrik 3D antik vadi; sıcak Akdeniz/Mezopotamya renk paleti (zümrüt yeşili, kadim toprak, sıcak aşı boyası, turkuaz su kanalları, parıldayan altın ışıklar).

---

## 🕹️ 2. Temel Oyun Döngüsü (Core Loop)

Kelime çözme eylemi, inşaat ilerlemesi ve bahçe bakımı birbirini doğrudan besleyen kesintisiz bir döngü oluşturur:

```
[Kelime Bulmacası Çöz] 
       ↓ (Altın, Kadim Tohum, Zaman İndirimi / -15 Dk Hızlandırma)
[Mağazadan Yapı & Fidan Satın Al]
       ↓ (20x20 Izgarada Boş Alana Konumlandır & Döndür)
[İşçi / Bahçıvan Atanması & Canlı 3D Şantiye / Yetişme Sayacı]
       ↓ (Bulmaca Çözerek Süreyi Kısalt & Frenzy / 2x Hız Modu)
[Yapı / Bitki Tamamlanması & Pasif Gelir / İpucu Üretimi]
       ↓ (Zamanla Aşınma / Kuruma Riski - Aşamalı Sağlık Durumu)
[Altın/Su ile Bakım Yap & Kadim Canlandırma Ritüeli ile Canlı Tut]
       ↓ (Yeni Parsel Kilidi Açmak İçin Haritayı Genişlet)
[Uzaklaş (Zoom-Out) & Komşu 20x20 Tematik Parseli Satın Al]
```

---

## 🏪 3. Mağaza, İnşaat Süreleri ve İşçi/Bahçıvan Sistemi

Mağazadan satın alınan her varlık; ızgara boyutu, yapım süresi, atanan özel işçi karakteri ve fonksiyonel bonusuyla birlikte gelir.

### Mağaza Kataloğu ve Özellik Matrisi

| Kategori | Öge Adı | Grid Alanı | İnşa / Yetişme Süresi | Atanan Karakter & Animasyon | İşlevsel Kazanım / Üretim |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Bitki** | Asırlık Zeytin Fidanı | 2x2 | 10 Saat | **Bahçıvan:** Sulama, çapa yapma | Bulmaca başına +%10 Altın bonusu |
| **Bitki** | Kadim Çınar Ağacı | 3x3 | 3 Gün | **Bahçıvan:** Destek dikme, budama | Günlük 1 ücretsiz harf ipucu |
| **Bitki** | Cennet Hurması | 2x2 | 1 Gün | **Bahçıvan:** Sulama, meyve toplama | Saatte 20 pasif Kadim Tohum üretimi |
| **Bitki** | Asma Bağları & Çardak | 3x2 | 16 Saat | **Bahçıvan:** Asma budama, sepet taşıma | Bulmacalarda +%15 süre/bonus çarpanı |
| **Yapı** | Yazıcı Kulübesi | 3x3 | 1 Gün | **Taş Ustası:** Çekiç vurma, taş yontma | Saatte 50 pasif Altın üretimi |
| **Yapı** | Kadim Gözlemevi (Rasathane) | 4x4 | 5 Gün | **Baş Mimar:** Harita inceleme, gök haritası | Bölüm sonu 2x çarpan ödülleri |
| **Yapı** | Bilgelik Külliyesi & Arşiv | 4x4 | 4 Gün | **Baş Mimar:** Harç karma, sütun yükseltme | Kelime çözümlerinde +25 Mana/Bilgelik |
| **Yapı** | Balıklıgöl & Su Kemeri | 4x3 | 2 Gün | **Taş Ustası:** Kanal örme, su bendleri | Çevredeki tüm bitkilerin aşınmasını %50 yavaşlatır |
| **Dekor** | Mermer Sütun / Antik Yol | 1x1 | 15 Dakika | **Çırak:** Taş taşıma, zemin döşeme | Yerleşke prestij puanı artışı |
| **İşçi** | Çırak & İşçi Çadırı | 2x2 | 2 Saat | **Çırak:** Çadır kurma, kamp ateşi | Maksimum aktif işçi kapasitesini +1 artırır |

### İşçi Havuzu & Hızlandırma Dinamiği
* **İşçi Havuzu (Worker Pool):** Başlangıçta 2 aktif işçi bulunur. Boşta işçi yoksa yeni inşaat başlatılamaz; yeni İşçi Çadırı kurularak kapasite artırılabilir.
* **Bulmaca ile Süre Kısaltma:** Her çözülen standart kelime, devam eden tüm aktif inşaat/yetişme sürelerinden **15 dakika** düşürür.
* **Kritik Kelimeler & Frenzy:** Uzun veya zorlu bilgelik kelimeleri çözüldüğünde **1 saat boyunca 2x İşçi Hızı (Frenzy Modu)** aktifleşir ve 3D sahneye altın tozu partikülleri yayılır.

---

## 🗺️ 4. Modüler Harita & 20x20 Parsel Genişletme (Chunk System)

Oyun alanı modüler parsel mimarisiyle sonsuz bir antik vadiye dönüşür:

### Bölge ve Parsel Mimarisi
* **Ana Birim (Chunk):** Her bağımsız inşaat alanı 20x20 ızgaradan (400 hücre) oluşur.
* **Dünya Koordinatlandırması:** Parseller (ChunkX, ChunkY) koordinatlarıyla tanımlanır:
  * `(0, 0)` -> **Kadim Merkez Bahçesi** (Başlangıçta Açık)
  * `(1, 0)` -> **Zeytinlik Vadisi** (Bitişik / Kilitli - Verimli Toprak Bonusu)
  * `(0, 1)` -> **Kadim Arşiv Tepesi** (Bitişik / Kilitli - Bilgelik Üretim Bonusu)
  * `(-1, 0)` -> **Nil Havzası & Sarnıç** (Bitişik / Kilitli - Su Kaynağı & Hızlı Büyüme)
  * `(0, -1)` -> **Rasathane Platosu** (Bitişik / Kilitli - Yıldız İpuçları Bonusu)
* **Bitişiklik Kuralı:** Yeni bir parsel açabilmek için mevcut açık parsellerden en az birine doğrudan sınır komşusu olunmalıdır.
* **Sonsuz Prosedürel Genişleme:** Ana tematik biyomların ötesinde harita sonsuz şekilde dinamik parsellerle genişletilebilir.

### Kamera Modları
* **İnşa Modu (Yakın Çekim - %60 Ekran):** 20x20 alan içinde detaylı yerleştirme, döndürme, sulama ve işçi takibi.
* **Harita / Genişleme Modu (Zoom-Out):** İki parmakla uzaklaşıldığında veya harita butonuyla kamera yükselir; kilitli komşu parseller üzerlerindeki antik sis örtüsü (Fog of War) ve altın maliyet etiketiyle görünür hale gelir.

---

## 🥀 5. Eskime, Bakımsızlık & Canlandırma Mekaniği (Degradation System)

Bitkilerin ve binaların bakımsız kalması oyunu terk ettiren bir ceza değil, sahiplenme duygusunu besleyen görsel bir derinliktir.

### Aşamalı Sağlık Durumu (State Machine)

| Aşama | Sağlık | Bitki Görseli | Yapı Görseli | Gerekli Eylem / Maliyet |
| :--- | :--- | :--- | :--- | :--- |
| **1. Parlak** | %100 - %70 | Canlı zümrüt yeşili, çiçekli, ışık partikülleri | Pürüzsüz taşlar, yanan meşaleler, %100 tam üretim | — |
| **2. İhmal Edilmiş** | %69 - %30 | Yapraklar sararmış, çiçekler dökülmüş | Yüzeyde çatlaklar, sarmaşıklar, %50 üretim | Düşük Altın / Su ile Sulama |
| **3. Harap / Kuru** | %29 - %1 | Tamamen kuru kahverengi dallar | Çatısı çökmüş, üretim tamamen durmuş | Yenileme Maliyeti (Orta Altın) |
| **4. Enkaz** | %0 | Çorak toprak lekesi | Moloz ve taş yığını | Enkaz temizleme + Yeniden inşa |

* **"Öldürme, Uyut İlkesi":** Uzun süre oyuna girmeyen oyuncuların varlıkları **maksimum Aşama 3 (Harap)** seviyesinde dondurulur; varlıklar asla kalıcı olarak silinmez/enkaza dönüşmez.
* **Dinamik Solma Efekti (Color Lerp):** Bitkiler ve binalar sağlık yüzdelerine göre canlı yeşil/parlak tondan kuru sarı/kahverengi ve çatlak mat dokuya yumuşak bir geçiş yapar.
* **Kadim Canlandırma Ritüeli:** İhmal edilmiş bahçeler tek tek sulanabileceği gibi, tek bir dokunuşla veya çözülen özel bir Bilgelik Kelimesiyle tüm bahçe aynı anda canlandırılabilir.

---

## 📱 6. UI & Ekran Düzeni (60/40 Entegre Hibrit)

* **Üst Bölüm (%60 - 3D Sahne):**
  * Pan, rotate ve pinch-to-zoom destekli akıcı Native 3D izometrik kamera.
  * Mağazadan 20x20 ızgaraya sürükle-bırak / dokun-yerleştir ve döndürme kontrolleri.
  * Devam eden inşaatların üzerinde canlı mini geri sayım sayaçları, sağlık barları ve animasyonlu işçiler.
  * Tam ekran genişletme ve harita zoom-out butonları.
* **Alt Bölüm (%40 - Bulmaca Alanı):**
  * Optimize edilmiş harf çarkı, soru tahtası ve ipucu butonları.
  * Çözülen kelimelerden üst 3D sahnedeki ilgili şantiyelere doğru süzülen altın ve hızlandırma (-15 dk) parçacıkları.

---

## 🌙 7. Çevrimdışı İlerleme & Pasif Ekonomi (Idle Loop)

* **8 Saatlik Depolama Havuzu:** Oyuncu çevrimdışıyken tamamlanan binalar 8 saate kadar pasif altın ve tohum üretir.
* **Çevrimdışı İnşaat Simülasyonu:** Arka planda geçen gerçek süre hesaplanarak tamamlanan yapılar hazır hale getirilir.
* **"Kadim Bereket" Hoş Geldin Modalı:** Oyuna dönüldüğünde çevrimdışı kazanılan toplam altın, tamamlanan yapılar ve bahçe durumu özetlenerek tek tuşla toplanır.

---

## 🚀 8. Performans ve Render Optimizasyon Kuralları

1. **Native GPU Impeller / Canvas Pipeline:** Sıfır gecikmeli, 60 FPS akıcı mobil render.
2. **Frustum & Chunk Culling:** Ekranda görünmeyen uzak parsellerin 3D mesh'leri render kuyruğundan çıkarılır; yalnızca mantıksal sayaçlar çalışır.
3. **LOD (Level of Detail):** Zoom-out harita modunda detaylı ağaç ve bina modelleri hafif geometrik formlara dönüşür.
4. **Paylaşımlı Doku Atlası & Hafif Mesh'ler:** GPU Draw Call yükü minimumda tutularak düşük pil tüketimi sağlanır.
