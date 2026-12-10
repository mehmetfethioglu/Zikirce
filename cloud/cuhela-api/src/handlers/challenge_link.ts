import { errorResponse } from '../utils';

const CHALLENGE_CODE_RE = /^[A-Za-z0-9_-]{4,40}$/;
const ROOM_CODE_RE = /^[A-Za-z0-9]{4,12}$/;
const PLAY_STORE_URL = 'https://play.google.com/store/apps/details?id=com.akarworks.cuhela';
const DEFAULT_APP_STORE_URL = 'https://apps.apple.com/tr/search?term=C%C3%BChela';

function escapeHtml(raw: string): string {
  return raw
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function buildAutoLaunchScript(
  customSchemeUrl: string,
  androidIntentPath: string,
  appStoreUrl: string,
): string {
  return `<script>
(function(){
  var ua = navigator.userAgent || '';
  var playStoreUrl = ${JSON.stringify(PLAY_STORE_URL)};
  var appStoreUrl = ${JSON.stringify(appStoreUrl)};
  if (/Android/i.test(ua)) {
    location.replace('intent://${androidIntentPath}#Intent;scheme=cuhela;package=com.akarworks.cuhela;S.browser_fallback_url=' + encodeURIComponent(playStoreUrl) + ';end');
  } else if (/iPhone|iPad|iPod/i.test(ua)) {
    var appOpened = false;
    function markOpened() { appOpened = true; }
    window.addEventListener('pagehide', markOpened);
    document.addEventListener('visibilitychange', function () {
      if (document.hidden) markOpened();
    });
    location.href = '${customSchemeUrl}';
    setTimeout(function () {
      if (!appOpened && !document.hidden) {
        location.replace(appStoreUrl);
      }
    }, 1400);
  }
})();
</script>`;
}

export function handleChallengeLanding(rawCode: string, env?: Env): Response {
  const code = decodeURIComponent(rawCode).trim();
  if (!CHALLENGE_CODE_RE.test(code)) {
    return errorResponse('INVALID_CHALLENGE_CODE', 'Geçersiz meydan okuma kodu', 400);
  }

  const safeCode = escapeHtml(code);
  const parts = code.split('-');
  const rawDate = parts[0] ?? '';
  const dateLabel =
    rawDate.length === 8
      ? `${rawDate.slice(6, 8)}.${rawDate.slice(4, 6)}.${rawDate.slice(0, 4)}`
      : 'Günün 27 Sorusu';
  const targetScore = parts.length >= 3 && /^\d{1,6}$/.test(parts[2]) ? parts[2] : null;
  const displayCode = `CUHELA-${safeCode}`;
  const deepLink = `cuhela://challenge/${safeCode}`;
  const rawAppStoreUrl = (env as { APP_STORE_URL?: string } | undefined)?.APP_STORE_URL?.trim();
  const appStoreUrl = rawAppStoreUrl || DEFAULT_APP_STORE_URL;
  const appStoreButton = `<a class="btn alt" href="${escapeHtml(appStoreUrl)}">App Store'dan İndir</a>`;

  const ogTitle = escapeHtml(`Cühela • ${dateLabel} Meydan Okuması`);
  const ogDesc = targetScore
    ? escapeHtml(`Hedef Skor: ${targetScore} Puan — Aynı 27 soru çarkında birebir düello!`)
    : 'Aynı 27 soru çarkında birebir Türkçe kelime ve vecize düellosu!';

  const scoreBadge = targetScore
    ? `<div class="pill">Hedef Skor: <strong>${escapeHtml(targetScore)} Puan</strong></div>`
    : '<div class="pill">Aynı 27 Soru • Adil Düello</div>';

  const html = `<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Cühela • 27 Soru Meydan Okuması</title>
  <meta property="og:type" content="website">
  <meta property="og:title" content="${ogTitle}">
  <meta property="og:description" content="${ogDesc}">
  <style>
    body{font-family:system-ui,-apple-system,sans-serif;background:#FCFBF8;color:#1B1917;margin:0;padding:24px;display:grid;place-items:center;min-height:100vh}
    .card{max-width:440px;width:100%;background:#fff;border:2px solid #1B1917;border-radius:24px;padding:26px;box-shadow:0 5px 0 #1B1917;text-align:center}
    .hero{background:linear-gradient(180deg,#F6C636,#EDA61E);margin:-26px -26px 20px;padding:22px;border-bottom:2px solid #1B1917;border-radius:22px 22px 0 0}
    h1{margin:0 0 6px;font-size:22px;font-weight:900}
    .sub{margin:0;font-size:13.5px;font-weight:700}
    .pill{display:inline-block;margin:10px 0 14px;padding:6px 14px;border-radius:999px;background:#EAF5F3;border:1.5px solid #53968C;color:#274C56;font-size:13px;font-weight:800}
    .code{font-family:ui-monospace,monospace;font-size:15px;font-weight:800;padding:12px;border-radius:14px;background:#F4F1EA;border:1.5px dashed #6B655B;margin:10px 0 18px;user-select:all}
    .btn{display:block;width:100%;box-sizing:border-box;text-decoration:none;background:#53968C;color:#fff;border:2px solid #1B1917;border-radius:16px;padding:13px 16px;font-weight:900;font-size:15px;box-shadow:0 3px 0 #1B1917;margin-bottom:10px}
    .btn.alt{background:#FCFBF8;color:#1B1917}
    .hint{font-size:12px;color:#6B655B;line-height:1.5;margin-top:8px}
  </style>
  ${buildAutoLaunchScript(deepLink, `challenge/${safeCode}`, appStoreUrl)}
</head>
<body>
  <main class="card">
    <div class="hero">
      <h1>Cühela • Meydan Okuma</h1>
      <p class="sub">${escapeHtml(dateLabel)} • Aynı 27 Soru Çarkı</p>
    </div>
    ${scoreBadge}
    <p>Bu meydan okumada arkadaşınla harfi harfine aynı 27 soru karşına çıkacak.</p>
    <div class="code">${displayCode}</div>
    <a class="btn" href="${deepLink}">Cühela'da Aç ve Yarış</a>
    <a class="btn alt" href="${PLAY_STORE_URL}">Google Play'den İndir</a>
    ${appStoreButton}
    <p class="hint">Uygulama otomatik açılmazsa yukarıdaki <strong>Cühela'da Aç ve Yarış</strong> düğmesine dokunabilirsin.</p>
  </main>
</body>
</html>`;

  return new Response(html, {
    status: 200,
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'public, max-age=300',
    },
  });
}

export function handleDuelLanding(rawCode: string, env?: Env): Response {
  const code = decodeURIComponent(rawCode).trim().toUpperCase();
  if (!ROOM_CODE_RE.test(code)) {
    return errorResponse('INVALID_DUEL_CODE', 'Geçersiz canlı düello kodu', 400);
  }

  const safeCode = escapeHtml(code);
  const deepLink = `cuhela://duel/${safeCode}`;
  const rawAppStoreUrl = (env as { APP_STORE_URL?: string } | undefined)?.APP_STORE_URL?.trim();
  const appStoreUrl = rawAppStoreUrl || DEFAULT_APP_STORE_URL;
  const appStoreButton = `<a class="btn alt" href="${escapeHtml(appStoreUrl)}">App Store'dan İndir</a>`;

  const html = `<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Cühela • Canlı 27 Soru Düellosu (${safeCode})</title>
  <meta property="og:type" content="website">
  <meta property="og:title" content="Cühela • Canlı 1v1 Kelime Düellosu">
  <meta property="og:description" content="Aynı anda 3-2-1 sayımıyla başla, rakibinin hangi harfte olduğunu canlı gör! Oda: ${safeCode}">
  <style>
    body{font-family:system-ui,-apple-system,sans-serif;background:#162E35;color:#1B1917;margin:0;padding:24px;display:grid;place-items:center;min-height:100vh}
    .card{max-width:440px;width:100%;background:#FFFDF8;border:2px solid #274C56;border-radius:24px;padding:26px;box-shadow:0 6px 0 #0E1F24;text-align:center}
    .hero{background:linear-gradient(180deg,#E7A84E,#D96C2C);color:#fff;margin:-26px -26px 20px;padding:22px;border-bottom:2px solid #274C56;border-radius:22px 22px 0 0}
    h1{margin:0 0 6px;font-size:22px;font-weight:900}
    .sub{margin:0;font-size:13.5px;font-weight:700}
    .code{font-family:ui-monospace,monospace;font-size:22px;font-weight:900;letter-spacing:3px;padding:12px;border-radius:14px;background:#FDF0D2;border:1.5px solid #E7A84E;color:#1B363E;margin:12px 0 18px;user-select:all}
    .btn{display:block;width:100%;box-sizing:border-box;text-decoration:none;background:#3E8E7E;color:#fff;border:2px solid #274C56;border-radius:16px;padding:14px 16px;font-weight:900;font-size:15px;box-shadow:0 3px 0 #274C56;margin-bottom:10px}
    .btn.alt{background:#FFFDF8;color:#1B363E}
    .hint{font-size:12px;color:#4F6F78;line-height:1.5;margin-top:8px}
  </style>
  ${buildAutoLaunchScript(deepLink, `duel/${safeCode}`, appStoreUrl)}
</head>
<body>
  <main class="card">
    <div class="hero">
      <h1>Cühela • Canlı Düello</h1>
      <p class="sub">Eşzamanlı Başlangıç &bull; 1 Dakika Geçerli</p>
    </div>
    <p>Arkadaşın seni bekliyor! Bağlandığında <strong>3-2-1</strong> geri sayımıyla aynı anda başlayacaksınız.</p>
    <div class="code">${safeCode}</div>
    <a class="btn" href="${deepLink}">Canlı Düelloyu Aç ve Başla</a>
    <a class="btn alt" href="${PLAY_STORE_URL}">Google Play'den İndir</a>
    ${appStoreButton}
  </main>
</body>
</html>`;

  return new Response(html, {
    status: 200,
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'public, max-age=120',
    },
  });
}

export function handleAppleAppSiteAssociation(): Response {
  const payload = {
    applinks: {
      apps: [],
      details: [
        {
          appID: '9LZTZ73KP5.com.akarworks.cuhela',
          paths: ['/d/*', '/c/*'],
        },
      ],
    },
  };
  return new Response(JSON.stringify(payload), {
    status: 200,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'public, max-age=3600',
    },
  });
}

export function handleAssetLinks(): Response {
  const payload = [
    {
      relation: ['delegate_permission/common.handle_all_urls'],
      target: {
        namespace: 'android_app',
        package_name: 'com.akarworks.cuhela',
        sha256_cert_fingerprints: [
          'FB:7E:E5:E8:8A:BB:EA:6B:62:E6:21:CE:CA:6C:F2:F6:C1:1A:D5:41:23:5C:5B:1D:0F:F2:62:19:5A:08:B6:AB',
          '39:16:3F:FF:AE:14:4D:84:AF:5F:18:B9:11:43:34:2C:6F:06:0F:03:D7:2D:85:AA:30:E8:C5:75:F6:8C:2D:64',
          '98:D8:4E:AB:0C:0C:55:B6:39:29:F3:CD:60:BC:54:A5:96:D9:F8:38:5F:4B:89:93:66:8A:C3:88:B3:CD:29:09',
          '52:15:DC:17:FA:2D:C7:65:43:27:CF:2B:AB:63:FE:59:A7:52:08:8A:D5:53:03:DD:E2:22:7D:8C:07:34:45:EA',
        ],
      },
    },
  ];
  return new Response(JSON.stringify(payload), {
    status: 200,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'public, max-age=3600',
    },
  });
}
