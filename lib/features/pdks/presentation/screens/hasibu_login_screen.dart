import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import 'hasibu_settings_view.dart';
import 'login_cloud_session_widgets.dart';
import 'login_form_widgets.dart';
import 'login_security_dialogs.dart';

/// Hasibu Kurumsal Oturum Açma (Login Gate) Ekranı.
/// - Tek birleşik Kullanıcı Adı / Kart No + Parola formu sunar; yönetici, yetkili
///   kullanıcı veya personel hesabı otomatik algılanır.
/// - Kayıtlı kullanıcı isimleri güvenlik nedeniyle gizlenir; yalnızca "Kullanıcı adını hatırla"
///   işaretliyse son oturum açılan kullanıcı adı otomatik doldurulur.
/// - Üst bölümde Hasibu marka logosu, sağında minimalist Bulut Oturumu, Kılavuz (`i`) ve Tema seçici yer alır.
/// - Merkezde Ayarlar'dan gelen işletmenin kendi logosu ve işletme adı görüntülenir.
/// - İlk kurulum admin bilgisi güncellenene kadar gösterilir; ilk girişte zorunlu parola güncellemesi ister.
class HasibuLoginScreen extends ConsumerStatefulWidget {
  const HasibuLoginScreen({super.key});

  @override
  ConsumerState<HasibuLoginScreen> createState() => _HasibuLoginScreenState();
}

class _HasibuLoginScreenState extends ConsumerState<HasibuLoginScreen> {
  late final TextEditingController _usernameOrCardCtrl;
  late final TextEditingController _passwordOrPinCtrl;
  late final FocusNode _passwordFocusNode;
  bool _obscurePassword = true;
  bool _rememberUsername = true;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _usernameOrCardCtrl = TextEditingController();
    _passwordOrPinCtrl = TextEditingController();
    _passwordFocusNode = FocusNode();
    _loadSavedLoginPreferences();
  }

  Future<void> _loadSavedLoginPreferences() async {
    final prefs = await ref.read(loginPreferencesServiceProvider).load();
    if (!mounted) return;
    setState(() {
      _rememberUsername = prefs.rememberUsername;
      if (_usernameOrCardCtrl.text.trim().isEmpty &&
          prefs.rememberUsername &&
          prefs.username.isNotEmpty) {
        _usernameOrCardCtrl.text = prefs.username;
        _passwordOrPinCtrl.clear();
      }
    });
  }

  @override
  void dispose() {
    _usernameOrCardCtrl.dispose();
    _passwordOrPinCtrl.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _fillInitialAdminCredentials(String adminUsername) {
    setState(() {
      _usernameOrCardCtrl.text = adminUsername;
      _passwordOrPinCtrl.text = CompanySettings.defaultAdminPassword;
    });
    _passwordFocusNode.requestFocus();
  }

  void _handleCloudSessionUpdated(LoginCloudSessionDialogOutcome outcome) {
    if (!mounted) return;
    setState(() {
      if (outcome.infoMessage != null) {
        _infoMessage = outcome.infoMessage;
      }
      final suggested = outcome.suggestedUsername?.trim() ?? '';
      if (suggested.isNotEmpty) {
        _usernameOrCardCtrl.text = suggested;
        _passwordOrPinCtrl.clear();
      }
    });
    if ((outcome.suggestedUsername ?? '').trim().isNotEmpty) {
      _passwordFocusNode.requestFocus();
    }
  }

  Future<void> _submitLogin() async {
    final notifier = ref.read(pdksDashboardProvider.notifier);
    final result = notifier.attemptUnifiedLogin(
      identifier: _usernameOrCardCtrl.text,
      password: _passwordOrPinCtrl.text,
    );

    bool authenticated = false;
    UserRole resolvedRole = result.resolvedRole ?? UserRole.admin;
    final resolvedUser = result.resolvedUsername.isNotEmpty
        ? result.resolvedUsername
        : _usernameOrCardCtrl.text.trim();

    if (result.outcome == AdminLoginOutcome.requiresInitialPasswordUpdate) {
      if (!mounted) return;
      authenticated = await showForceAdminPasswordUpdateDialog(
        context,
        username: resolvedUser,
        currentPassword: _passwordOrPinCtrl.text,
      );
      resolvedRole = UserRole.admin;
    } else {
      authenticated = result.outcome == AdminLoginOutcome.authenticated;
    }

    if (authenticated) {
      unawaited(
        ref.read(loginPreferencesServiceProvider).save(
              rememberUsername: _rememberUsername,
              username: resolvedUser,
              role: resolvedRole,
            ),
      );
    }
  }

  void _toggleRememberUsername(bool next) {
    final cleanUser = _usernameOrCardCtrl.text.trim();
    setState(() => _rememberUsername = next);
    unawaited(
      ref.read(loginPreferencesServiceProvider).save(
            rememberUsername: next,
            username: cleanUser,
            role: UserRole.admin,
          ),
    );
  }

  Future<void> _openForgotPassword() async {
    final recoveredUsername = await showForgotPasswordDialog(
      context,
      initialIdentifier: _usernameOrCardCtrl.text.trim(),
    );
    if (!mounted || recoveredUsername == null || recoveredUsername.isEmpty) {
      return;
    }
    setState(() {
      _usernameOrCardCtrl.text = recoveredUsername;
      _passwordOrPinCtrl.clear();
      _infoMessage =
          '✓ Parolanız güncellendi. Yeni parolanız ile oturum açabilirsiniz.';
    });
    _passwordFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final companySettings = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings),
    );
    final errorMsg = ref.watch(
      pdksDashboardProvider.select((s) => s.authSession.errorMessage),
    );
    final pal = HasibuPalette.of(context);
    final isCompact = MediaQuery.sizeOf(context).width < 480;

    return Scaffold(
      backgroundColor: pal.bg,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isCompact ? 14 : 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              padding: EdgeInsets.all(isCompact ? 18 : 28),
              decoration: BoxDecoration(
                color: pal.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: pal.border),
                boxShadow: [
                  BoxShadow(
                    color:
                        Colors.black.withValues(alpha: pal.isDark ? 0.28 : 0.05),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LoginTopActionBar(onSessionUpdated: _handleCloudSessionUpdated),
                  const SizedBox(height: 16),
                  LoginCompanyHeader(companySettings: companySettings),
                  if (companySettings.requiresInitialAdminPasswordChange) ...[
                    const SizedBox(height: 16),
                    LoginInitialSetupCard(
                      adminUsername: companySettings.adminUsername,
                      onFillCredentials: () => _fillInitialAdminCredentials(
                        companySettings.adminUsername,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  LoginCredentialsFields(
                    usernameCtrl: _usernameOrCardCtrl,
                    passwordCtrl: _passwordOrPinCtrl,
                    passwordFocusNode: _passwordFocusNode,
                    obscurePassword: _obscurePassword,
                    rememberUsername: _rememberUsername,
                    onToggleObscure: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    onToggleRemember: _toggleRememberUsername,
                    onForgotPassword: _openForgotPassword,
                    onSubmit: _submitLogin,
                  ),
                  if (_infoMessage != null) ...[
                    const SizedBox(height: 8),
                    LoginFeedbackBanner(message: _infoMessage!, isError: false),
                  ],
                  if (errorMsg != null) ...[
                    const SizedBox(height: 12),
                    LoginFeedbackBanner(message: errorMsg, isError: true),
                  ],
                  const SizedBox(height: 16),
                  LoginSubmitFooter(onSubmit: _submitLogin),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
