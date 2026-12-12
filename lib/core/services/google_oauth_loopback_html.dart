import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

String generatePkceCodeVerifier() {
  final rng = math.Random.secure();
  final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
  return base64UrlEncode(bytes)
      .replaceAll('=', '')
      .replaceAll('+', '-')
      .replaceAll('/', '_');
}

String generatePkceCodeChallenge(String verifier) {
  final digest = sha256.convert(utf8.encode(verifier));
  return base64UrlEncode(digest.bytes)
      .replaceAll('=', '')
      .replaceAll('+', '-')
      .replaceAll('/', '_');
}

const String _loopbackPageStyles = '''
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #0f172a;
      color: #f8fafc;
      margin: 0;
      padding: 32px 16px;
      display: flex;
      justify-content: center;
    }
    .card {
      max-width: 700px;
      width: 100%;
      background: #1e293b;
      border: 1px solid #334155;
      border-radius: 16px;
      padding: 28px;
      box-shadow: 0 20px 40px rgba(0,0,0,0.45);
    }
    h1 { margin: 0 0 8px 0; font-size: 22px; color: #38bdf8; }
    p { color: #cbd5e1; font-size: 14px; line-height: 1.55; }
    .step-box {
      background: #0f172a;
      border: 1px solid #334155;
      border-radius: 12px;
      padding: 18px;
      margin-top: 18px;
    }
    .step-title { font-weight: 700; font-size: 15px; color: #f8fafc; margin-bottom: 8px; }
    label { display: block; font-size: 12px; color: #94a3b8; margin-top: 12px; margin-bottom: 4px; }
    input[type="text"], input[type="email"], input[type="password"] {
      width: 100%;
      box-sizing: border-box;
      padding: 10px 12px;
      border-radius: 8px;
      border: 1px solid #475569;
      background: #1e293b;
      color: #f8fafc;
      font-size: 14px;
    }
    .btn {
      display: inline-block;
      margin-top: 12px;
      padding: 11px 18px;
      border-radius: 8px;
      font-weight: 600;
      font-size: 14px;
      text-decoration: none;
      cursor: pointer;
      border: none;
    }
    .btn-primary { background: #2563eb; color: #fff; }
    .btn-emerald { background: #10b981; color: #052e16; }
    .btn-outline { background: transparent; border: 1px solid #64748b; color: #cbd5e1; }
    .code-pill { background: #334155; padding: 2px 6px; border-radius: 4px; font-family: monospace; font-size: 12px; }
''';

String _buildPkceSectionHtml({
  required int port,
  required String escapedEmail,
  required String escapedClientId,
  required String escapedClientSecret,
}) {
  return '''
    <div class="step-box">
      <div class="step-title">Yöntem 1 (ihasibu Google Cloud Console OAuth 2.0 PKCE ile Doğrudan Oturum Açma)</div>
      <p style="margin: 4px 0 8px 0;">
        Google Cloud Console'da <b>ihasibu</b> projesi için oluşturduğunuz <b>Masaüstü Uygulaması (Desktop App)</b> veya
        <b>Web Uygulaması</b> (Yönlendirme URI: <span class="code-pill">http://127.0.0.1:$port/oauth2callback</span>) bilgilerini girip doğrudan Google hesabınızla giriş yapın:
      </p>
      <form action="/start_pkce" method="GET">
        <label>Google E-Posta Adresiniz (Oturum Açılacak Hesap):</label>
        <input type="email" name="email" value="$escapedEmail" placeholder="ornek@gmail.com" />
        <label>Google Cloud OAuth 2.0 Client ID (.apps.googleusercontent.com):</label>
        <input type="text" name="client_id" id="clientIdInput" value="$escapedClientId" placeholder="123456789-abcdef.apps.googleusercontent.com" required />
        <label>Google Cloud OAuth 2.0 Client Secret (Masaüstü/Web İstemcisi için Gerekliyse):</label>
        <input type="password" name="client_secret" value="$escapedClientSecret" placeholder="GOCSPX-..." />
        <button type="submit" class="btn btn-emerald">
          Google Hesabım ile Doğrudan Oturum Aç (PKCE OAuth 2.0) ↗
        </button>
      </form>
    </div>''';
}

String _buildPlaygroundSectionHtml({required String escapedEmail}) {
  const playgroundUrl =
      'https://developers.google.com/oauthplayground/#step1&apisSelect=https%3A%2F%2Fwww.googleapis.com%2Fauth%2Fdrive.file%2Chttps%3A%2F%2Fwww.googleapis.com%2Fauth%2Fuserinfo.email';
  return '''
    <div class="step-box">
      <div class="step-title">Yöntem 2 (Hızlı Giriş - Hazır Google OAuth 2.0 Playground Köprüsü)</div>
      <p style="margin: 4px 0 10px 0;">
        1. Aşağıdaki mavi butona tıklayarak Google'ın resmi OAuth 2.0 yetkilendirme sayfasını açın ve Google hesabınızla giriş yapın.<br/>
        2. Açılan sayfada mavi <b>"Authorize APIs"</b> ve ardından <b>"Exchange authorization code for tokens"</b> butonuna basın.<br/>
        3. Üretilen <span class="code-pill">ya29....</span> ile başlayan <b>Access token</b> değerini aşağıdaki kutuya yapıştırıp <b>"Google API ile Doğrula ve Hasibu'da Oturum Aç"</b> butonuna tıklayın.
      </p>
      <a class="btn btn-primary" href="$playgroundUrl" target="_blank" rel="noopener">
        1. Google OAuth 2.0 Giriş Sayfasını Aç (developers.google.com) ↗
      </a>
      <form action="/callback" method="GET" style="margin-top: 14px;">
        <label>Google E-Posta Adresiniz:</label>
        <input type="email" name="email" value="$escapedEmail" placeholder="ornek@gmail.com" />
        <label>Google OAuth 2.0 Erişim Anahtarı (Access Token - ya29...):</label>
        <input type="text" name="access_token" required placeholder="ya29.a0AeDClZ..." />
        <button type="submit" class="btn btn-emerald">
          2. Google API ile Doğrula ve Hasibu'da Oturum Aç ✓
        </button>
      </form>
    </div>''';
}

String buildLoopbackLoginHtml({
  required int port,
  required String loginHintEmail,
  required String customClientId,
  String customClientSecret = '',
  String pkceCodeChallenge = '',
}) {
  final escapedEmail = const HtmlEscape().convert(loginHintEmail);
  final escapedClientId = const HtmlEscape().convert(customClientId);
  final escapedClientSecret = const HtmlEscape().convert(customClientSecret);
  final pkceSection = _buildPkceSectionHtml(
    port: port,
    escapedEmail: escapedEmail,
    escapedClientId: escapedClientId,
    escapedClientSecret: escapedClientSecret,
  );
  final playgroundSection = _buildPlaygroundSectionHtml(escapedEmail: escapedEmail);

  return '''
<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="utf-8" />
  <title>Hasibu (ihasibu) • Google OAuth 2.0 & E-Posta Oturum Açma</title>
  <style>$_loopbackPageStyles</style>
</head>
<body>
  <div class="card">
    <h1>Hasibu (ihasibu) • Google E-Posta ile Oturum Açma & Drive Köprüsü</h1>
    <p>
      Edge tarayıcınızda açık olan Google hesabınızla doğrudan oturum açabilir ve Hasibu
      veritabanınızı <b>AES-256-GCM</b> şifreli olarak Google Drive ile eşitleyebilirsiniz.
    </p>
$pkceSection
$playgroundSection
    <div style="margin-top: 18px; text-align: right;">
      <a class="btn btn-outline" href="/cancel">İptal Et</a>
    </div>
  </div>
</body>
</html>
''';
}

String buildFragmentExtractorHtml(int port) {
  return '''
<!DOCTYPE html>
<html lang="tr">
<head><meta charset="utf-8" /><title>Google OAuth 2.0 Yönlendiriliyor...</title></head>
<body style="background:#0f172a;color:#f8fafc;font-family:sans-serif;padding:40px;text-align:center;">
  <h2>Google OAuth 2.0 Anahtarı Doğrulanıyor...</h2>
  <script>
    (function() {
      var hash = window.location.hash.substring(1);
      var params = new URLSearchParams(hash);
      var token = params.get('access_token');
      if (token) {
        window.location.replace('http://127.0.0.1:$port/callback?access_token=' + encodeURIComponent(token));
      } else {
        document.body.innerHTML = '<h3>Google OAuth yanıtında access_token bulunamadı.</h3><a href="/login" style="color:#38bdf8;">Geri Dön</a>';
      }
    })();
  </script>
</body>
</html>
''';
}

String buildResultHtml({
  required bool success,
  required String title,
  required String detail,
}) {
  final color = success ? '#10b981' : '#ef4444';
  final escapedTitle = const HtmlEscape().convert(title);
  final escapedDetail = const HtmlEscape().convert(detail);
  return '''
<!DOCTYPE html>
<html lang="tr">
<head><meta charset="utf-8" /><title>$escapedTitle</title></head>
<body style="background:#0f172a;color:#f8fafc;font-family:sans-serif;padding:48px;text-align:center;">
  <div style="max-width:520px;margin:0 auto;background:#1e293b;border:2px solid $color;border-radius:16px;padding:28px;">
    <h2 style="color:$color;margin-top:0;">$escapedTitle</h2>
    <p style="color:#cbd5e1;line-height:1.5;">$escapedDetail</p>
    ${success ? '' : '<p style="margin-top:20px;"><a href="/login" style="color:#38bdf8;font-weight:bold;">← Giriş Ekranına Geri Dön</a></p>'}
  </div>
</body>
</html>
''';
}
