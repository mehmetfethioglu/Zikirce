import { errorResponse } from '../utils';

const CHALLENGE_CODE_RE = /^[A-Za-z0-9_-]{4,40}$/;

function escapeHtml(raw: string): string {
  return raw
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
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
  const playStoreUrl = 'https://play.google.com/store/apps/details?id=com.akarworks.cuhela';
  const rawAppStoreUrl = (env as { APP_STORE_URL?: string } | undefined)?.APP_STORE_URL?.trim();
  const appStoreButton = rawAppStoreUrl
    ? `<a class="btn alt" href="${escapeHtml(rawAppStoreUrl)}">App Store'dan İndir</a>`
    : `<p class="hint"><strong>iPhone / iPad:</strong> Cühela yüklüyse yukarıdaki <em>Cühela'da Aç</em> butonunu kullanabilir veya App Store'da <strong>Cühela</strong> aratabilirsin.</p>`;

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
    <a class="btn alt" href="${playStoreUrl}">Google Play'den İndir</a>
    ${appStoreButton}
    <p class="hint">Uygulama yüklüyse Profil &rarr; Sıralama &rarr; <strong>Meydan Oku Kodu</strong> bölümüne yukarıdaki kodu yapıştırabilirsin.</p>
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
