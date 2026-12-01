import 'package:flutter/material.dart';
import 'tv_focusable.dart';

class GoogleOAuthSheetHeader extends StatelessWidget {
  final Color primaryTextColor;
  final VoidCallback onRefresh;
  final VoidCallback onClose;

  const GoogleOAuthSheetHeader({
    super.key,
    required this.primaryTextColor,
    required this.onRefresh,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Text('☁️ ', style: TextStyle(fontSize: 20)),
              Text(
                'Google ile Giriş Yap',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TvFocusable(
                borderRadius: 10,
                onPressed: onRefresh,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.refresh_rounded),
                ),
              ),
              const SizedBox(width: 6),
              TvFocusable(
                borderRadius: 10,
                onPressed: onClose,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class GoogleOAuthTvControlStrip extends StatelessWidget {
  final bool isDark;
  final Color accentColor;
  final Color primaryTextColor;
  final VoidCallback onOpenKeyboard;
  final VoidCallback onClickApprove;
  final VoidCallback onScrollDown;

  const GoogleOAuthTvControlStrip({
    super.key,
    required this.isDark,
    required this.accentColor,
    required this.primaryTextColor,
    required this.onOpenKeyboard,
    required this.onClickApprove,
    required this.onScrollDown,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A241E) : const Color(0xFFECF3F0),
        border: Border(
          bottom: BorderSide(color: accentColor.withValues(alpha: 0.25)),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TvFocusable(
            autofocus: true,
            borderRadius: 12,
            onPressed: onOpenKeyboard,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.keyboard_rounded, size: 17, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    '✍️ E-posta / Şifre Yaz (Kumanda OK)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          TvFocusable(
            borderRadius: 12,
            onPressed: onClickApprove,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFB57D15).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFB57D15)),
              ),
              child: Text(
                '👆 Hesap Seç / İleri / İzin Ver (OK)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: primaryTextColor,
                ),
              ),
            ),
          ),
          TvFocusable(
            borderRadius: 12,
            onPressed: onScrollDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '🔽 Aşağı Kaydır',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GoogleOAuthErrorView extends StatelessWidget {
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color accentColor;
  final String errorMessage;
  final VoidCallback onRetry;

  const GoogleOAuthErrorView({
    super.key,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 56,
              color: Color(0xFFD1495B),
            ),
            const SizedBox(height: 16),
            Text(
              'İnternet Bağlantısı Yok',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage.isNotEmpty
                  ? errorMessage
                  : 'Google hesabınıza bağlanmak için lütfen internet bağlantınızı (Wi-Fi veya Mobil Veri) açın ve tekrar deneyin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: secondaryTextColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(
                'Yeniden Dene',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
