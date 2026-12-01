import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/google_oauth_sheet.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/session_manager_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../dashboard/presentation/widgets/account_switcher_sheet.dart';
import '../../../dashboard/presentation/widgets/session_pin_dialog.dart';
import '../../data/session_account_repository.dart';
import '../widgets/session_edit_profile_dialog.dart';
import '../widgets/session_management_cards.dart';
import '../widgets/session_management_dialogs.dart';

class SessionManagementScreen extends ConsumerStatefulWidget {
  const SessionManagementScreen({super.key});

  @override
  ConsumerState<SessionManagementScreen> createState() =>
      _SessionManagementScreenState();
}

class _SessionManagementScreenState
    extends ConsumerState<SessionManagementScreen> {
  static const List<String> _avatarPresets = [
    'assets/images/avatar_male_1.png',
    'assets/images/avatar_male_2.png',
    'assets/images/avatar_male_3.png',
    'assets/images/avatar_female_1.png',
    'assets/images/avatar_female_2.png',
    'assets/images/avatar_female_3.png',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionProvider.notifier).syncCloudProfiles();
    });
  }

  Future<void> _showEditProfileDialog(UserSession session) async {
    final result = await showDialog<({String name, String avatar})>(
      context: context,
      builder: (_) => SessionEditProfileDialog(
        session: session,
        avatarPresets: _avatarPresets,
      ),
    );
    if (result != null && result.name.trim().isNotEmpty) {
      final updated = session.copyWith(
        displayName: result.name.trim(),
        avatar: result.avatar,
      );
      await ref.read(sessionProvider.notifier).updateSession(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil bilgileri ve fotoğrafı güncellendi.'),
          ),
        );
      }
    }
  }

  Future<void> _handlePinAction(UserSession session) async {
    if (!session.hasPin) {
      final newPin = await SessionPinDialog.showCreate(
        context,
        title: '${session.displayName} için PIN Belirle',
      );
      if (newPin != null) {
        await ref.read(sessionProvider.notifier).setPin(session.id, newPin);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN koruması aktif edildi.')),
          );
        }
      }
      return;
    }

    final action = await SessionManagementDialogs.showPinActionSheet(context);
    if (action == 'remove') {
      await _removePinForSession(session);
    } else if (action == 'change') {
      await _changePinForSession(session);
    }
  }

  Future<void> _removePinForSession(UserSession session) async {
    if (!mounted) return;
    final verified = await SessionPinDialog.showVerify(
      context,
      title: 'PIN Kaldırma Onayı',
      subtitle: 'Korumayı kaldırmak için mevcut PIN kodunuzu girin',
      onVerify: (pin) => SessionManagerService.verifyPin(session, pin),
    );
    if (!verified) return;
    await ref.read(sessionProvider.notifier).removePin(session.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN koruması kaldırıldı.')),
      );
    }
  }

  Future<void> _changePinForSession(UserSession session) async {
    if (!mounted) return;
    final verified = await SessionPinDialog.showVerify(
      context,
      title: 'Mevcut PIN Doğrulama',
      onVerify: (pin) => SessionManagerService.verifyPin(session, pin),
    );
    if (!verified || !mounted) return;
    final newPin = await SessionPinDialog.showCreate(
      context,
      title: 'Yeni PIN Kodu Belirle',
    );
    if (newPin != null) {
      await ref.read(sessionProvider.notifier).setPin(session.id, newPin);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN kodu başarıyla değiştirildi.')),
        );
      }
    }
  }

  Future<void> _handleGoogleAction(UserSession session) async {
    if (!session.isCloud) {
      await _connectGoogleForSession(session);
      return;
    }
    final action =
        await SessionManagementDialogs.showGoogleActionSheet(context, session);
    if (action == 'sync') {
      await _syncSingleCloudSession(session);
    } else if (action == 'disconnect') {
      await _disconnectGoogleForSession(session);
    }
  }

  Future<void> _syncSingleCloudSession(UserSession session) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bulut yedeğindeki profil bilgileri eşitleniyor...'),
        duration: Duration(seconds: 1),
      ),
    );
    await ref
        .read(sessionProvider.notifier)
        .syncCloudProfileForSession(session.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bulut profili güncellendi.')),
      );
    }
  }

  Future<void> _disconnectGoogleForSession(UserSession session) async {
    if (!mounted) return;
    final confirm =
        await SessionManagementDialogs.confirmDisconnectGoogle(context, session);
    if (confirm) {
      final updated = session.copyWith(isCloud: false, clearEmail: true);
      await ref.read(sessionProvider.notifier).updateSession(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google bulut hesabı bağlantısı kesildi.'),
          ),
        );
      }
    }
  }

  Future<void> _connectGoogleForSession(UserSession session) async {
    final success =
        await GoogleOAuthSheet.startOAuth(context, sessionId: session.id);
    if (!success) return;
    final email = await SessionAccountRepository.readLinkedGoogleEmail(session);
    if (email == null || email.isEmpty) return;

    final updated = session.copyWith(isCloud: true, email: email);
    await ref.read(sessionProvider.notifier).updateSession(updated);
    await ref
        .read(sessionProvider.notifier)
        .syncCloudProfileForSession(session.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$email hesabı bu profile başarıyla bağlandı.')),
      );
    }
  }

  Future<void> _handleDeleteSession(UserSession session) async {
    final allSessions = ref.read(sessionListProvider);
    if (allSessions.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Son kalan ana oturum silinemez.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final confirm =
        await SessionManagementDialogs.confirmDeleteSession(context, session);
    if (confirm) {
      final success =
          await ref.read(sessionProvider.notifier).deleteSession(session.id);
      if (mounted && success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${session.displayName} profili silindi.')),
        );
      }
    }
  }

  Future<void> _handleSwitch(UserSession session) async {
    final active = ref.read(activeSessionProvider);
    if (session.id == active.id) return;
    if (session.hasPin && session.pinHash != null) {
      final verified = await SessionPinDialog.showVerify(
        context,
        title: '${session.displayName} Profilini Aç',
        onVerify: (pin) => SessionManagerService.verifyPin(session, pin),
      );
      if (!verified) return;
    }
    final success = await ref.read(sessionProvider.notifier).switchSession(
          session.id,
          bypassPinCheck: true,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      success
          ? SnackBar(
              content: Text('${session.displayName} profiline geçildi.'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            )
          : const SnackBar(
              content: Text('Oturum değiştirilemedi.'),
              backgroundColor: Colors.redAccent,
            ),
    );
    if (success) HapticService.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sessionState = ref.watch(sessionProvider);
    final activeSession = sessionState.activeSession;
    final allSessions = sessionState.sessions;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.cardBackground,
        elevation: 0,
        title: Text(
          'Oturum ve Hesap Yönetimi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        iconTheme: IconThemeData(color: colors.primaryText),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Bulut Profillerini Eşitle',
            onPressed: () async {
              HapticService.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Bulut profilleri güncelleniyor...'),
                  duration: Duration(seconds: 1),
                ),
              );
              await ref
                  .read(sessionProvider.notifier)
                  .syncCloudProfiles(forceNetwork: true);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bulut profilleri başarıyla eşitlendi.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          const SessionInfoBanner(),
          const SizedBox(height: 20),
          Text(
            'KAYITLI PROFİLLER (${allSessions.length})',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 12),
          for (final session in allSessions)
            SessionProfileTileCard(
              session: session,
              isActive: session.id == activeSession.id,
              canDelete: allSessions.length > 1,
              onSwitch: () => _handleSwitch(session),
              onEdit: () => _showEditProfileDialog(session),
              onPinAction: () => _handlePinAction(session),
              onGoogleAction: () => _handleGoogleAction(session),
              onDelete: () => _handleDeleteSession(session),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => AccountSwitcherSheet.show(context),
              icon: const Icon(Icons.person_add_rounded, size: 20),
              label: Text(
                context.l10n.translate('Session_AddNewProfile'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
