import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/google_oauth_sheet.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/session_manager_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../data/account_switcher_repository.dart';
import 'account_switcher_sections.dart';
import 'create_local_session_dialog.dart';
import 'session_pin_dialog.dart';

class AccountSwitcherSheet extends ConsumerStatefulWidget {
  const AccountSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AccountSwitcherSheet(),
    );
  }

  @override
  ConsumerState<AccountSwitcherSheet> createState() =>
      _AccountSwitcherSheetState();
}

class _AccountSwitcherSheetState extends ConsumerState<AccountSwitcherSheet> {
  bool _isCreatingSession = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionProvider.notifier).syncCloudProfiles();
    });
  }

  Future<void> _handleSwitch(UserSession session) async {
    final active = ref.read(activeSessionProvider);
    if (session.id == active.id) {
      Navigator.of(context).pop();
      return;
    }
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
    if (success) {
      HapticService.lightImpact();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${session.displayName} oturumuna geçildi.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Oturum değiştirilemedi.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showCreateLocalDialog() async {
    final result = await showDialog<({String name, String avatar, String? pin})>(
      context: context,
      builder: (_) => const CreateLocalSessionDialog(),
    );
    if (result == null || result.name.trim().isEmpty) return;

    setState(() => _isCreatingSession = true);
    try {
      final newSession =
          await ref.read(sessionProvider.notifier).createLocalSession(
                name: result.name.trim(),
                avatar: result.avatar,
                pin: result.pin,
              );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${newSession.displayName} oturumu oluşturuldu ve açıldı.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingSession = false);
    }
  }

  Future<void> _showCreateCloudDialog() async {
    final tempSessionId = 'usr_${DateTime.now().millisecondsSinceEpoch}';
    final success =
        await GoogleOAuthSheet.startOAuth(context, sessionId: tempSessionId);
    if (!success) return;

    setState(() => _isCreatingSession = true);
    try {
      final profile =
          await AccountSwitcherRepository.readCloudSessionProfile(tempSessionId);
      final created =
          await ref.read(sessionProvider.notifier).createCloudSession(
                id: tempSessionId,
                name: profile.name,
                avatar: profile.avatar,
                email: profile.email,
              );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${created.displayName} (${profile.email}) bulut oturumu açıldı.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingSession = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.statusBrightness == Brightness.light;
    final sessionState = ref.watch(sessionProvider);
    final activeSession = sessionState.activeSession;
    final allSessions = sessionState.sessions;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.15),
            blurRadius: 30,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AccountSwitcherHeader(
              onManage: () {
                Navigator.of(context).pop();
                context.push('/sessions');
              },
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: allSessions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final s = allSessions[index];
                  return AccountSwitcherSessionTile(
                    session: s,
                    isActive: s.id == activeSession.id,
                    onTap: () => _handleSwitch(s),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _isCreatingSession
                    ? null
                    : () => AccountSwitcherAddPickerSheet.show(
                          context,
                          onPickLocal: _showCreateLocalDialog,
                          onPickCloud: _showCreateCloudDialog,
                        ),
                icon: _isCreatingSession
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle_outline_rounded, size: 20),
                label: Text(
                  _isCreatingSession
                      ? 'Oturum Hazırlanıyor...'
                      : 'Yeni Oturum Ekle',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
