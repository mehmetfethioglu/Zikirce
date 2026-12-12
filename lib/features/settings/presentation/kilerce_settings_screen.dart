import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/config/kilerce_contact_config.dart';
import '../../../core/services/kilerce_backup_service.dart';
import '../../../core/services/kilerce_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../kiler/domain/expiry_reminder_service.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../monetization/presentation/paywall_screen.dart';
import '../../recipes/data/kilerce_cloud_recipe_client.dart';
import 'widgets/settings_common_widgets.dart';
import 'widgets/settings_extra_sections.dart';
import 'widgets/settings_notifications_section.dart';

/// Dedicated full-page settings screen for Kilerce (Pro, Ads, Theme, Backup, Privacy).
class KilerceSettingsScreen extends StatefulWidget {
  const KilerceSettingsScreen({super.key});

  @override
  State<KilerceSettingsScreen> createState() => _KilerceSettingsScreenState();
}

class _KilerceSettingsScreenState extends State<KilerceSettingsScreen> {
  bool _isAdFree = false;
  Duration _remainingPro = Duration.zero;
  int _adProgress = 0;
  int _dailyPassesUsed = 0;
  final int _dailyPassesLimit = SubscriptionService.maxDailyRewardPasses;
  bool _sktRemindersEnabled = true;
  bool _morningMenuRemindersEnabled = true;
  int _morningHour = KilerceNotificationService.defaultMorningHour;
  int _morningMinute = KilerceNotificationService.defaultMorningMinute;
  bool _notificationsAllowed = true;
  String _appUserId = '';
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsState();
  }

  Future<void> _loadSettingsState() async {
    final results = await Future.wait<dynamic>([
      SubscriptionService.instance.isAdFree(),
      SubscriptionService.instance.getRemainingAdFreeDuration(),
      SubscriptionService.instance.getRewardAdProgress(),
      SubscriptionService.instance.getDailyRewardPassesUsed(),
      ExpiryReminderService.instance.isEnabled(),
      KilerceCloudRecipeClient.instance.getOrCreateAppUserId(),
      KilerceNotificationService.instance.loadSettings(),
      KilerceNotificationService.instance.areNotificationsEnabled(),
    ]);
    if (!mounted) return;
    final notifySettings = results[6] as KilerceNotificationSettings;
    setState(() {
      _isAdFree = results[0] as bool;
      _remainingPro = results[1] as Duration;
      _adProgress = results[2] as int;
      _dailyPassesUsed = results[3] as int;
      _sktRemindersEnabled = results[4] as bool;
      _appUserId = results[5] as String;
      _morningMenuRemindersEnabled = notifySettings.morningMenuEnabled;
      _morningHour = notifySettings.morningHour;
      _morningMinute = notifySettings.morningMinute;
      _notificationsAllowed = results[7] as bool;
    });
  }

  String get _formattedMorningTime {
    final hh = _morningHour.toString().padLeft(2, '0');
    final mm = _morningMinute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _requestNotificationPermission() async {
    final granted = await KilerceNotificationService.instance.requestPermission();
    await KilerceNotificationService.instance.syncAllReminders();
    if (!mounted) return;
    setState(() => _notificationsAllowed = granted);
    _showSnackBar(
      granted
          ? 'Bildirimler açıldı! Hatırlatıcıların hazır.'
          : 'Bildirim izni kapalı kaldı. Dilediğin zaman cihaz ayarlarından açabilirsin.',
      granted ? AppColors.primaryEmerald : AppColors.cautionGold,
    );
  }

  Future<void> _pickMorningTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _morningHour, minute: _morningMinute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _morningHour = picked.hour;
      _morningMinute = picked.minute;
    });
    await KilerceNotificationService.instance.setMorningTime(
      picked.hour,
      picked.minute,
    );
    await KilerceNotificationService.instance.syncAllReminders();
  }

  Future<void> _toggleMorningMenu(bool val) async {
    setState(() => _morningMenuRemindersEnabled = val);
    await KilerceNotificationService.instance.setMorningMenuEnabled(val);
    if (val && !_notificationsAllowed) {
      await _requestNotificationPermission();
    } else {
      await KilerceNotificationService.instance.syncMorningMenuReminder();
    }
  }

  Future<void> _toggleSktReminders(bool val) async {
    setState(() => _sktRemindersEnabled = val);
    await ExpiryReminderService.instance.setEnabled(val);
    if (!val) return;
    if (!_notificationsAllowed) {
      await _requestNotificationPermission();
    }
    await ExpiryReminderService.instance.triggerNow();
  }

  Future<void> _sendTestNotification() async {
    if (!_notificationsAllowed) {
      await _requestNotificationPermission();
    }
    final sent =
        await KilerceNotificationService.instance.sendTestNotification();
    if (!mounted) return;
    _showSnackBar(
      sent
          ? 'Örnek bildirim gönderildi, bildirim çubuğuna göz at!'
          : 'Bildirim gösterilemedi. Cihaz bildirim iznini kontrol edebilirsin.',
      sent ? AppColors.primaryEmerald : AppColors.cautionGold,
    );
  }

  Future<void> _openFeedbackEmail() async {
    final opened = await KilerceNotificationService.instance.openEmailClient(
      to: KilerceContactConfig.supportEmail,
      subject: 'Kilerce Geri Bildirim',
      body: 'Merhaba Kilerce Ekibi,\n\n',
    );
    if (opened || !mounted) return;
    await Clipboard.setData(
      const ClipboardData(text: KilerceContactConfig.supportEmail),
    );
    if (!mounted) return;
    _showSnackBar(
      'E-posta adresi panoya kopyalandı.',
      AppColors.primaryEmerald,
    );
  }

  String _formatProDuration(Duration d) {
    if (d.inDays > 300) return 'Ömür Boyu / Pro Aktif';
    if (d.inDays > 0) return '${d.inDays} Gün ${d.inHours % 24} Saat kaldı';
    if (d.inHours > 0) return '${d.inHours} Saat ${d.inMinutes % 60} dk kaldı';
    if (d.inMinutes > 0) return '${d.inMinutes} dk kaldı';
    return 'Aktif';
  }

  Future<void> _openPaywall() async {
    await PaywallScreen.show(context);
    if (!mounted) return;
    await _loadSettingsState();
  }

  Future<void> _restorePurchases() async {
    setState(() => _isBusy = true);
    final res = await SubscriptionService.instance.restoreProPurchases();
    await _loadSettingsState();
    if (!mounted) return;
    setState(() => _isBusy = false);
    _showSnackBar(
      res.message,
      res.success ? AppColors.primaryEmerald : AppColors.cautionGold,
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _isBusy = true);
    try {
      final jsonStr = await KilerceBackupService.exportFullBackupJson();
      if (!mounted) return;
      await Share.share(jsonStr, subject: 'Kilerce Tam Yedek');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Yedek oluşturulamadı: $e', AppColors.dangerRed);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _showRestoreBackupDialog() async {
    final jsonInput = await showDialog<String>(
      context: context,
      builder: (_) => const RestoreBackupDialog(),
    );
    if (jsonInput == null || jsonInput.isEmpty || !mounted) return;
    setState(() => _isBusy = true);
    try {
      final ok = await KilerceBackupService.importFullBackupJson(jsonInput);
      if (!mounted) return;
      _showSnackBar(
        ok
            ? 'Tüm Kilerce verileri başarıyla geri yüklendi.'
            : 'Geçersiz yedek formatı, veriler geri yüklenemedi.',
        ok ? AppColors.primaryEmerald : AppColors.dangerRed,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copySupportId() async {
    if (_appUserId.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _appUserId));
    if (!mounted) return;
    _showSnackBar(
      'Destek kimliği panoya kopyalandı.',
      AppColors.primaryEmerald,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Ayarlar',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          ProAndAdsHeroCard(
            isPro: _isAdFree,
            proDurationText: _formatProDuration(_remainingPro),
            adProgress: _adProgress,
            dailyPassesUsed: _dailyPassesUsed,
            dailyPassesLimit: _dailyPassesLimit,
            isBusy: _isBusy,
            onOpenPaywall: _openPaywall,
            onRestorePurchases: _restorePurchases,
          ),
          const SizedBox(height: 20),
          const SettingsAccountSection(),
          const SizedBox(height: 20),
          SettingsNotificationsSection(
            notificationsAllowed: _notificationsAllowed,
            morningMenuRemindersEnabled: _morningMenuRemindersEnabled,
            sktRemindersEnabled: _sktRemindersEnabled,
            formattedMorningTime: _formattedMorningTime,
            onRequestPermission: _requestNotificationPermission,
            onToggleMorningMenu: _toggleMorningMenu,
            onPickMorningTime: _pickMorningTime,
            onToggleSkt: _toggleSktReminders,
            onSendTestNotification: _sendTestNotification,
          ),
          const SizedBox(height: 20),
          SettingsFeedbackAndBackupSections(
            isBusy: _isBusy,
            onOpenFeedbackEmail: _openFeedbackEmail,
            onExportBackup: _exportBackup,
            onShowRestoreBackupDialog: _showRestoreBackupDialog,
          ),
          const SizedBox(height: 20),
          SettingsLegalAndFooterSection(
            appUserId: _appUserId,
            onCopySupportId: _copySupportId,
          ),
        ],
      ),
    );
  }
}
