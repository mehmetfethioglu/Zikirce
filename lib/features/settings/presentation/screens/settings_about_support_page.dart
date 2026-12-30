import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../dashboard/presentation/widgets/whats_new_bottom_sheet.dart';
import '../widgets/organic_recommend_rate_tile.dart';
import '../widgets/settings_avatar_and_modals.dart';
import '../widgets/settings_ios_list_kit.dart';
import 'widgets_preview_screen.dart';

/// Tam sayfa Destek, Geri Bildirim, Araçlar & Hakkında ayarları ekranı.
class SettingsAboutSupportPage extends StatefulWidget {
  final String defaultUserEmail;
  final bool initialExpandFeedback;

  const SettingsAboutSupportPage({
    super.key,
    this.defaultUserEmail = '',
    this.initialExpandFeedback = false,
  });

  @override
  State<SettingsAboutSupportPage> createState() =>
      _SettingsAboutSupportPageState();
}

class _SettingsAboutSupportPageState extends State<SettingsAboutSupportPage> {
  late final TextEditingController _emailController;
  late final TextEditingController _messageController;
  late bool _isFeedbackExpanded;
  bool _isSendingFeedback = false;
  String? _selectedFeedbackType;
  String _versionName = ChangelogService.effectiveVersionName;
  int _versionCode = ChangelogService.effectiveVersionCode;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.defaultUserEmail);
    _messageController = TextEditingController();
    _isFeedbackExpanded = widget.initialExpandFeedback;
    _loadRuntimeVersion();
  }

  Future<void> _loadRuntimeVersion() async {
    final v = await ChangelogService.getRuntimeVersion();
    if (mounted) {
      setState(() {
        _versionName = v.versionName;
        _versionCode = v.versionCode;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  Future<void> _sendFeedback(AppLocalizations l10n) async {
    final message = _messageController.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.isTurkish ? 'Lütfen bir mesaj yazın.' : 'Please write a message.',
          ),
        ),
      );
      return;
    }
    final types = l10n.isTurkish
        ? const ['Geliştirme Önerisi', 'Hata Bildirimi', 'Soru/Diğer']
        : const ['Improvement Suggestion', 'Bug Report', 'Question/Other'];
    final selected = (_selectedFeedbackType != null && types.contains(_selectedFeedbackType))
        ? _selectedFeedbackType!
        : types.first;
    final userEmail = _emailController.text.trim();
    final body = l10n.isTurkish
        ? 'Gönderen E-posta: ${userEmail.isEmpty ? 'Belirtilmedi' : userEmail}\n\nMesaj:\n$message'
        : 'Sender Email: ${userEmail.isEmpty ? 'Not specified' : userEmail}\n\nMessage:\n$message';

    setState(() => _isSendingFeedback = true);
    try {
      final uri = Uri(
        scheme: 'mailto',
        path: 'theakar@windowslive.com',
        query: _encodeQueryParameters({
          'subject': l10n.isTurkish ? 'Zikirce Geri Bildirim: $selected' : 'Zikirce Feedback: $selected',
          'body': body,
        }),
      );
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.isTurkish ? 'E-posta istemcisi açılıyor...' : 'Opening email client...')),
        );
        _messageController.clear();
        setState(() => _isFeedbackExpanded = false);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.isTurkish ? 'E-posta uygulaması açılamadı.' : 'Could not open email app.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.isTurkish ? 'Geri bildirim gönderilemedi.' : 'Could not send feedback.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingFeedback = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return SettingsDetailScaffold(
      title: l10n.settingsAboutSection,
      children: [
        SettingsSectionLabel(title: l10n.settingsFeedbackTitle),
        _FeedbackExpandableCard(
          isExpanded: _isFeedbackExpanded,
          isSending: _isSendingFeedback,
          selectedType: _selectedFeedbackType,
          emailController: _emailController,
          messageController: _messageController,
          colors: colors,
          l10n: l10n,
          onToggle: () => setState(() => _isFeedbackExpanded = !_isFeedbackExpanded),
          onTypeChanged: (v) => setState(() => _selectedFeedbackType = v),
          onSubmit: () => _sendFeedback(l10n),
        ),
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Paylaş & Değerlendir' : 'Share & Rate',
        ),
        const OrganicRecommendRateTile(),
        SettingsSectionLabel(title: l10n.settingsAboutSection),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.widgets_rounded,
              iconBgColor: const Color(0xFF0A84FF),
              title: l10n.isTurkish ? 'Ana Ekran Widget\'ları' : 'Home Screen Widgets',
              subtitle: l10n.isTurkish ? '9 farklı widget\'ı inceleyin ve ekleyin' : 'Explore and add 9 custom widgets',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WidgetsPreviewScreen())),
            ),
            SettingsNavigationTile(
              icon: Icons.menu_book_rounded,
              iconBgColor: const Color(0xFF8E8E93),
              title: l10n.settingsFiqhLibrary,
              onTap: () => showSettingsFiqhLibraryModal(context, colors),
            ),
            SettingsNavigationTile(
              icon: Icons.help_center_rounded,
              iconBgColor: const Color(0xFF34C759),
              title: l10n.translate('Settings_GuideBtn'),
              subtitle: l10n.isTurkish ? 'Adım adım kullanım rehberi ve interaktif tanıtım' : 'Step-by-step user manual and feature showcase',
              onTap: () => context.push('/guide'),
            ),
            SettingsNavigationTile(
              icon: Icons.rocket_launch_rounded,
              iconBgColor: const Color(0xFFFF9500),
              title: l10n.translate('Settings_ChangelogTileTitle'),
              subtitle: l10n.translate('Settings_ChangelogTileSubtitle'),
              onTap: () {
                HapticService.selectionClick();
                WhatsNewBottomSheet.showHistory(context);
              },
            ),
            SettingsNavigationTile(
              icon: Icons.verified_user_rounded,
              iconBgColor: const Color(0xFF5856D6),
              title: l10n.settingsPrivacyPolicy,
              onTap: () => context.push('/privacy'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Center(
          child: Column(
            children: [
              Text(
                ChangelogService.formatVersionLabel(isTurkish: l10n.isTurkish, versionName: _versionName, versionCode: _versionCode),
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 4),
              Text(l10n.translate('Settings_AllRightsReserved'), style: TextStyle(fontSize: 10, color: colors.secondaryTextAlt)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeedbackExpandableCard extends StatelessWidget {
  final bool isExpanded;
  final bool isSending;
  final String? selectedType;
  final TextEditingController emailController;
  final TextEditingController messageController;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onToggle;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onSubmit;

  const _FeedbackExpandableCard({
    required this.isExpanded,
    required this.isSending,
    required this.selectedType,
    required this.emailController,
    required this.messageController,
    required this.colors,
    required this.l10n,
    required this.onToggle,
    required this.onTypeChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final types = l10n.isTurkish
        ? const ['Geliştirme Önerisi', 'Hata Bildirimi', 'Soru/Diğer']
        : const ['Improvement Suggestion', 'Bug Report', 'Question/Other'];
    final currentType = (selectedType != null && types.contains(selectedType)) ? selectedType! : types.first;

    return SettingsGroupedCard(
      padding: const EdgeInsets.all(14),
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: [
              const Text('✉️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(child: Text(l10n.settingsFeedbackTitle, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colors.primaryText))),
              Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: colors.secondaryTextAlt),
            ],
          ),
        ),
        if (isExpanded) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: colors.cardBackgroundAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: colors.borderStroke)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: currentType,
                isExpanded: true,
                dropdownColor: colors.cardBackgroundAlt,
                items: types.map((t) => DropdownMenuItem(value: t, child: Text(t, style: TextStyle(fontSize: 12.5, color: colors.primaryText)))).toList(),
                onChanged: onTypeChanged,
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(hintText: l10n.settingsFeedbackEmailPlaceholder, filled: true, fillColor: colors.cardBackgroundAlt, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: messageController,
            maxLines: 4,
            minLines: 3,
            decoration: InputDecoration(hintText: l10n.settingsFeedbackMessagePlaceholder, filled: true, fillColor: colors.cardBackgroundAlt, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: colors.accent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
              onPressed: isSending ? null : onSubmit,
              child: isSending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(l10n.settingsSendFeedbackBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ],
    );
  }
}
