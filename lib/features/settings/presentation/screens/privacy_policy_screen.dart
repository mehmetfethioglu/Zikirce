import 'package:flutter/material.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/theme/app_theme_colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.primaryText),
          onPressed: () => safePopOrGo(context, fallbackLocation: '/'),
        ),
        title: Text(
          'Gizlilik Politikası',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
        children: [
          // Başlık
          Center(
            child: Column(
              children: [
                Text(
                  'Gizlilik Politikası',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Son güncelleme: 17 Ekim 2026',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.secondaryTextAlt,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: colors.borderStroke, thickness: 1),
          const SizedBox(height: 12),

          // Giriş
          Text(
            'Zikirce ("Uygulama"), kullanıcılarının gizliliğine büyük önem verir. Bu gizlilik politikası, uygulamanın veri toplama, kullanma ve koruma uygulamalarını açıklamaktadır.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 20),

          // Bölüm 1
          _PrivacySectionTitle('1. Toplanan Veriler', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Zikirce, kişisel verilerinizi toplamaz, sunucularına göndermez ve üçüncü taraflarla paylaşmaz.\n\n'
            'Uygulama içinde saklanan veriler:\n'
            '• Zikir sayaçları ve istatistikleri\n'
            '• Hatim takip verileri\n'
            '• Kullanıcı tercihleri (tema, bildirim ayarları)\n'
            '• Profil bilgileri (isteğe bağlı kullanıcı adı)\n\n'
            'Tüm bu veriler yalnızca cihazınızda (yerel depolama) saklanır.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 2
          _PrivacySectionTitle('2. Veri Depolama', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Tüm veriler cihazınızın yerel SQLite veritabanında saklanır. Veriler internet üzerinden herhangi bir sunucuya gönderilmez.\n\n'
            'İsteğe bağlı olarak:\n'
            '• Yerel yedekleme: Verilerinizi cihaz depolamanıza yedekleyebilirsiniz.\n'
            '• Google Drive yedekleme: Kendi Google hesabınıza yedekleme yapabilirsiniz. Bu durumda veriler yalnızca sizin Google Drive alanınızda saklanır.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 3
          _PrivacySectionTitle('3. İnternet Erişimi', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Uygulama aşağıdaki amaçlarla internet erişimi kullanır:\n'
            '• Namaz vakitlerini almak (Diyanet API)\n'
            '• Kur\'an meali, sesli tilavet ve tefsir verilerini indirmek\n'
            '• Google Drive yedekleme (isteğe bağlı)\n\n'
            'Hiçbir kişisel veri internet üzerinden gönderilmez.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 4
          _PrivacySectionTitle('4. Üçüncü Taraf Hizmetleri', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Zikirce reklam içermez ve hiçbir reklam/pazarlama takip (tracking) SDK\'sı kullanmaz.\n\n'
            'Uygulama tamamen ücretsizdir ve herhangi bir ticari amaç gütmemektedir.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 5
          _PrivacySectionTitle('5. İzinler ve Arka Plan Özellikleri', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Uygulama yalnızca ilgili özelliği kullandığınızda aşağıdaki izinleri talep eder:\n'
            '• Arka Planda Ses Oynatma (Audio): Kelime takipli Kur\'an-ı Kerim dinleme talimi, Mushaf tilaveti ve Mukabele hatim dinlemelerinin ekran kilitliyken veya uygulama arka plandayken kesintisiz devam etmesi için kullanılır.\n'
            '• Mikrofon: Ezber ve sesli talim modülünde kendi tilavetinizi kaydedip dinleyebilmeniz için kullanılır (ses kayıtları yalnızca cihazınızda işlenir, hiçbir sunucuya gönderilmez).\n'
            '• Kamera: Zikir halkası ve profil karekodlarını (QR) okutabilmeniz için kullanılır.\n'
            '• Fotoğraf / Dosya Erişimi: İsteğe bağlı profil fotoğrafı seçimi ve yerel yedek dosyalarını içe/dışa aktarmak için kullanılır.\n'
            '• Bildirim ve Titreşim: Namaz vakti hatırlatıcıları ve zikir sayacı dokunsal geri bildirimi için kullanılır.\n\n'
            'Tüm izinler yalnızca uygulamanın temel işlevselliği için gereklidir.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 6
          _PrivacySectionTitle('6. Çocukların Gizliliği', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Zikirce hiçbir kullanıcıdan kişisel veri toplamadığı için çocuklar dahil her yaş grubunun güvenle kullanabileceği bir uygulamadır.',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 20),

          // Bölüm 7
          _PrivacySectionTitle('7. İletişim', colors.primaryText),
          const SizedBox(height: 6),
          Text(
            'Bu gizlilik politikası hakkında sorularınız varsa bizimle iletişime geçebilirsiniz:\n\n'
            'E-posta: theakar@windowslive.com',
            style: TextStyle(fontSize: 13.5, height: 1.6, color: colors.primaryText),
          ),
          const SizedBox(height: 28),

          // Alt Bilgi Notu Kartı
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.cardBackgroundAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.borderStroke),
            ),
            child: Text(
              'Bu gizlilik politikası zaman zaman güncellenebilir. Değişiklikler uygulama içinden duyurulacaktır. Uygulamayı kullanmaya devam ederek güncel politikayı kabul etmiş sayılırsınız.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacySectionTitle extends StatelessWidget {
  final String title;
  final Color color;

  const _PrivacySectionTitle(this.title, this.color);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.bold,
        color: color,
      ),
    );
  }
}
