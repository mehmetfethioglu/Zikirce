import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/release/hasibu_release_notes.dart';
import '../../domain/pdks_models.dart';
import '../widgets/hasibu_user_guide_widgets.dart';
import 'hasibu_release_notes_dialog.dart';
import 'hasibu_settings_view.dart';
import 'login_cloud_session_widgets.dart';

/// Giriş ekranı üst çubuğu: Hasibu marka rozeti, Bulut Oturumu, Kullanım Kılavuzu (`i`) ve Tema seçici.
class LoginTopActionBar extends StatelessWidget {
  final ValueChanged<LoginCloudSessionDialogOutcome> onSessionUpdated;

  const LoginTopActionBar({
    super.key,
    required this.onSessionUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          key: const ValueKey('login_hasibu_brand'),
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/icon/hasibu_icon.png',
                width: 24,
                height: 24,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: pal.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              'Hasibu',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: pal.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoginCloudSessionIconButton(onSessionUpdated: onSessionUpdated),
            const SizedBox(width: 6),
            const HasibuGuideInfoButton(
              topicId: HasibuGuideTopicId.login,
              compact: true,
            ),
            const SizedBox(width: 6),
            const UserThemeSelectorBar(compact: true),
          ],
        ),
      ],
    );
  }
}

/// Giriş ekranı şirket logosu, şirket adı ve modül alt başlığı.
class LoginCompanyHeader extends StatelessWidget {
  final CompanySettings companySettings;

  const LoginCompanyHeader({
    super.key,
    required this.companySettings,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CompanyLogoBadge(
            key: const ValueKey('login_company_logo_badge'),
            settings: companySettings,
            size: 70,
            borderRadius: 16,
            preferCompanyMonogramWhenDefault: true,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          companySettings.displayCompanyNameForLogin,
          key: const ValueKey('login_company_name_text'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: pal.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Yüz Okutma (PDKS) • Devam/Devamsızlık • İzin & Personel',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: pal.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Kullanıcı adı/kart no, parola, hatırla kutusu ve şifremi unuttum satırı.
class LoginCredentialsFields extends StatelessWidget {
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final FocusNode passwordFocusNode;
  final bool obscurePassword;
  final bool rememberUsername;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool> onToggleRemember;
  final VoidCallback onForgotPassword;
  final VoidCallback onSubmit;

  const LoginCredentialsFields({
    super.key,
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.passwordFocusNode,
    required this.obscurePassword,
    required this.rememberUsername,
    required this.onToggleObscure,
    required this.onToggleRemember,
    required this.onForgotPassword,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('login_username_field'),
          controller: usernameCtrl,
          onSubmitted: (_) => onSubmit(),
          decoration: const InputDecoration(
            labelText: 'Kullanıcı Adı / Kart No',
            hintText: 'Kullanıcı adı veya personel kart no',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('login_password_field'),
          controller: passwordCtrl,
          focusNode: passwordFocusNode,
          obscureText: obscurePassword,
          onSubmitted: (_) => onSubmit(),
          decoration: InputDecoration(
            labelText: 'Parola',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: IconButton(
              onPressed: onToggleObscure,
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onToggleRemember(!rememberUsername),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          key: const ValueKey(
                            'login_remember_username_checkbox',
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          value: rememberUsername,
                          onChanged: (val) => onToggleRemember(val ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Kullanıcı adını hatırla',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: pal.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('login_forgot_password_button'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              onPressed: onForgotPassword,
              child: const Text(
                'Şifremi unuttum?',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Giriş ekranı bilgilendirme veya hata mesajı kutusu.
class LoginFeedbackBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const LoginFeedbackBanner({
    super.key,
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final Color color =
        isError ? const Color(0xFFDC2626) : const Color(0xFF0284C7);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isError ? 0.12 : 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Giriş butonu, açıklama metni ve Sürüm Notları bağlantısı alt bloğu.
class LoginSubmitFooter extends StatelessWidget {
  final VoidCallback onSubmit;

  const LoginSubmitFooter({
    super.key,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const ValueKey('login_submit_button'),
          style: FilledButton.styleFrom(
            backgroundColor:
                pal.isDark ? const Color(0xFF0284C7) : const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onSubmit,
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: const Text(
            'Oturum Aç',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Kullanıcı adınız veya personel kart numaranız ile giriş yapın; yetkileriniz otomatik yüklenir.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: pal.textMuted),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          key: const ValueKey('login_release_notes_button'),
          onPressed: () => showHasibuReleaseNotesDialog(context),
          icon: const Icon(Icons.new_releases_outlined, size: 16),
          label: const Text(
            'Sürüm Notları • v$hasibuAppVersion',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
