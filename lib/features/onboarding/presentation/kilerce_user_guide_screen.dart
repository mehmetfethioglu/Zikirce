import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/config/kilerce_contact_config.dart';
import '../../../../core/services/kilerce_notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kilerce_logo_mark.dart';
import '../domain/user_guide_service.dart';
import 'widgets/interactive_starter_pantry_slide.dart';
import 'widgets/user_guide_slide_card.dart';

/// Interactive 5-step first-launch user guide featuring a 30-second starter
/// pantry setup, morning alerts, safety tools, and recipe photo contributions.
class KilerceUserGuideScreen extends StatefulWidget {
  final bool markCompletedOnClose;

  const KilerceUserGuideScreen({
    super.key,
    this.markCompletedOnClose = true,
  });

  static Future<void> show(
    BuildContext context, {
    bool markCompletedOnClose = true,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => KilerceUserGuideScreen(
          markCompletedOnClose: markCompletedOnClose,
        ),
      ),
    );
  }

  @override
  State<KilerceUserGuideScreen> createState() => _KilerceUserGuideScreenState();
}

class _KilerceUserGuideScreenState extends State<KilerceUserGuideScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _notificationsActivated = false;

  static const List<GuideSlideSpec> _slides = [
    GuideSlideSpec(
      icon: Icons.eco_rounded,
      accentColor: AppColors.primaryEmerald,
      badge: '1 / 5 · Hoş Geldiniz',
      title: 'Kilerce\'ye Hoş Geldiniz',
      description:
          'Barkod tarama, akıllı kiler takibi ve elinizdeki malzemelere göre binlerce yemek tarifi tek yerde.',
      bullets: [
        'Buzdolabı, kiler ve dondurucudaki ürünlerinizi tek dokunuşla yönetin.',
        'Elinizdeki malzemelerle hemen pişirebileceğiniz tarifleri anında keşfedin.',
      ],
      showLogo: true,
    ),
    GuideSlideSpec(
      icon: Icons.kitchen_rounded,
      accentColor: AppColors.primaryMint,
      badge: '2 / 5 · 30 Saniyede İlk Kiler',
      title: 'Evinde Şu An Hangileri Var?',
      description: '',
      bullets: [],
      isInteractivePantrySlide: true,
    ),
    GuideSlideSpec(
      icon: Icons.notifications_active_rounded,
      accentColor: AppColors.cautionGold,
      badge: '3 / 5 · Sabah Hatırlatıcı',
      title: 'Haftalık Menü & Sabah Asistanı',
      description:
          'Bugünkü menün için dolapta eksik varsa sabah nazikçe haber veririz.',
      bullets: [
        'Menü oluşturduğunuzda eksik malzemeler otomatik kontrol edilir.',
        'Sabah saatinde bildirim alarak alışverişinizi erkenden planlayabilirsiniz.',
      ],
      isNotificationSlide: true,
    ),
    GuideSlideSpec(
      icon: Icons.verified_user_rounded,
      accentColor: AppColors.primaryEmerald,
      badge: '4 / 5 · Güvenlik & Menü',
      title: 'Gıda Güvenliği & Profil Menüsü',
      description:
          'E-kod analizi, aile hassasiyet profilleri ve Bakanlık kara listesi ile güvenle alışveriş yapın.',
      bullets: [
        'Sağ üstteki profil fotoğrafınıza dokunarak hesap, kara liste ve ayarlara ulaşın.',
        'Aile profilleriyle glutensiz, laktozsuz veya vegan uyarıları kişiselleştirin.',
      ],
    ),
    GuideSlideSpec(
      icon: Icons.add_a_photo_rounded,
      accentColor: AppColors.primaryEmerald,
      badge: '5 / 5 · Gerçek Tarif Görselleri',
      title: 'Yemek Görselleri & Katkınız',
      description: KilerceContactConfig.representativeImageDetailedNotice,
      bullets: [
        'İletişim e-postamız: ${KilerceContactConfig.supportEmail}',
        'Ayarlar > Geri Bildirim > Tarif Fotoğrafı Gönder üzerinden hızlıca paylaşabilirsiniz.',
      ],
      isPhotoContributionSlide: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkNotificationStatus();
  }

  Future<void> _checkNotificationStatus() async {
    final enabled =
        await KilerceNotificationService.instance.areNotificationsEnabled();
    if (!mounted) return;
    setState(() => _notificationsActivated = enabled);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _activateNotifications() async {
    final granted = await KilerceNotificationService.instance.requestPermission();
    await KilerceNotificationService.instance.setMorningMenuEnabled(true);
    await KilerceNotificationService.instance.syncAllReminders();
    if (!mounted) return;
    setState(() => _notificationsActivated = granted);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Sabah menü ve tazelik bildirimleri açıldı!'
              : 'Bildirim izni ayarlardan daha sonra açılabilir.',
        ),
        backgroundColor:
            granted ? AppColors.primaryEmerald : AppColors.cautionGold,
      ),
    );
  }

  Future<void> _finishGuide({bool requestPermissionIfLast = false}) async {
    if (widget.markCompletedOnClose) {
      await UserGuideService.instance.markCompleted();
    }
    if (requestPermissionIfLast) {
      unawaited(
        KilerceNotificationService.instance.requestPermissionIfNeededOnce(),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _GuideTopBar(onSkip: () => _finishGuide()),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  if (slide.isInteractivePantrySlide) {
                    return const InteractiveStarterPantrySlide();
                  }
                  return UserGuideSlideCard(
                    slide: slide,
                    notificationsActivated: _notificationsActivated,
                    onActivateNotifications: _activateNotifications,
                  );
                },
              ),
            ),
            _GuideBottomNav(
              slideCount: _slides.length,
              currentPage: _currentPage,
              isLastPage: isLastPage,
              onBack: () => _pageController.previousPage(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
              ),
              onNext: () {
                if (isLastPage) {
                  _finishGuide(requestPermissionIfLast: true);
                } else {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideTopBar extends StatelessWidget {
  final VoidCallback onSkip;

  const _GuideTopBar({required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          const KilerceLogoMark(size: 30, borderRadius: 9),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kullanım Kılavuzu',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: onSkip,
            child: Text(
              'Atla',
              style: TextStyle(
                color: context.textSecondaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideBottomNav extends StatelessWidget {
  final int slideCount;
  final int currentPage;
  final bool isLastPage;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _GuideBottomNav({
    required this.slideCount,
    required this.currentPage,
    required this.isLastPage,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: List.generate(slideCount, (index) {
                final active = index == currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 6),
                  width: active ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryEmerald
                        : context.cardBorderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
          if (currentPage > 0) ...[
            TextButton(onPressed: onBack, child: const Text('Geri')),
            const SizedBox(width: 6),
          ],
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isLastPage ? 'Başla' : 'İleri',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
