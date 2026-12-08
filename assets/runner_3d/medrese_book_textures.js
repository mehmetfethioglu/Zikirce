import * as THREE from './vendor/three.module.min.js';

const MAX_SPINE_TEX = 96;
const MAX_PLATE_TEX = 28;

export function makePageEdgeTexture() {
  const w = 128;
  const h = 256;
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const ctx = c.getContext('2d');

  ctx.fillStyle = '#f5e8cc';
  ctx.fillRect(0, 0, w, h);

  const edgeGrad = ctx.createLinearGradient(0, 0, w, 0);
  edgeGrad.addColorStop(0, 'rgba(130, 96, 56, 0.22)');
  edgeGrad.addColorStop(0.5, 'rgba(255, 252, 240, 0.14)');
  edgeGrad.addColorStop(1, 'rgba(130, 96, 56, 0.22)');
  ctx.fillStyle = edgeGrad;
  ctx.fillRect(0, 0, w, h);

  for (let y = 4; y < h; y += 5) {
    ctx.fillStyle = y % 10 === 0 ? 'rgba(155, 125, 85, 0.28)' : 'rgba(255, 250, 236, 0.24)';
    ctx.fillRect(0, y, w, 2);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

export function makeBookSpineTexture(shelf, book) {
  const w = 128;
  const h = 384;
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const ctx = c.getContext('2d');

  ctx.fillStyle = book.unlocked ? (shelf.accentHex || '#21756D') : '#2b4856';
  ctx.fillRect(0, 0, w, h);

  const grad = ctx.createLinearGradient(0, 0, w, 0);
  grad.addColorStop(0, 'rgba(0,0,0,0.16)');
  grad.addColorStop(0.28, 'rgba(255,244,214,0.22)');
  grad.addColorStop(0.75, 'rgba(0,0,0,0.06)');
  grad.addColorStop(1, 'rgba(0,0,0,0.20)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, w, h);

  // Top & bottom woven headband (şiraze) trim
  ctx.fillStyle = book.unlocked ? '#b8342a' : '#4a6b78';
  ctx.fillRect(10, 0, w - 20, 12);
  ctx.fillRect(10, h - 12, w - 20, 12);

  // Raised gold double-rules
  ctx.fillStyle = book.isCurrent ? '#ffe28a' : (book.unlocked ? '#e3b85e' : '#cfa65b');
  ctx.fillRect(10, 24, w - 20, 8);
  ctx.fillRect(10, 38, w - 20, 4);
  ctx.fillRect(10, h - 32, w - 20, 8);
  ctx.fillRect(10, h - 42, w - 20, 4);

  ctx.strokeStyle = book.isCurrent ? '#ffebaa' : (book.unlocked ? 'rgba(240,196,100,0.78)' : '#cfa65b');
  ctx.lineWidth = book.isCurrent ? 6 : 3.5;
  ctx.strokeRect(8, 14, w - 16, h - 28);

  // Illuminated Ottoman almond Şemse medallion
  ctx.fillStyle = book.unlocked ? 'rgba(249, 238, 212, 0.94)' : 'rgba(218, 232, 236, 0.90)';
  ctx.beginPath();
  ctx.ellipse(w * 0.5, h * 0.43, 36, 52, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = book.unlocked ? (book.isCurrent ? '#e6a82e' : '#c89438') : '#cfa65b';
  ctx.lineWidth = 3.5;
  ctx.stroke();

  ctx.fillStyle = book.unlocked ? '#102a34' : '#1b3440';
  ctx.font = 'bold 44px Georgia, serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(String(book.sessionNumber), w * 0.5, h * 0.44);

  if (!book.unlocked) {
    ctx.strokeStyle = '#e6be68';
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.arc(w * 0.5, h * 0.69, 11, Math.PI, 0);
    ctx.stroke();
    ctx.fillStyle = '#e6be68';
    ctx.fillRect(w * 0.5 - 14, h * 0.69, 28, 20);
    ctx.fillStyle = '#f4e4bf';
    ctx.font = 'bold 19px sans-serif';
    ctx.fillText('KİLİTLİ', w * 0.5, h * 0.80);
  } else {
    const stars = Math.max(0, Math.min(3, book.earnedStars || 0));
    let label = '';
    for (let i = 0; i < 3; i++) label += i < stars ? '★' : '☆';
    ctx.fillStyle = stars > 0 ? '#ffd866' : 'rgba(255,244,210,0.68)';
    ctx.font = 'bold 28px Georgia, serif';
    ctx.fillText(label, w * 0.5, h * 0.69);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

export function makeShelfPlateTexture(shelf, index, total) {
  const w = 512;
  const h = 64;
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const ctx = c.getContext('2d');

  ctx.fillStyle = '#102a34';
  ctx.fillRect(0, 0, w, h);
  ctx.strokeStyle = '#f2b94b';
  ctx.lineWidth = 4;
  ctx.strokeRect(3, 3, w - 6, h - 6);
  ctx.strokeStyle = 'rgba(242, 185, 75, 0.48)';
  ctx.lineWidth = 1.5;
  ctx.strokeRect(8, 8, w - 16, h - 16);

  ctx.fillStyle = '#fff2cf';
  ctx.font = 'bold 24px sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  const title = (shelf.title || '').toLocaleUpperCase('tr-TR');
  const medrese = shelf.medreseShortName || '';
  const suffix = shelf.unlocked ? '' : ` • KİLİTLİ (${shelf.price})`;
  ctx.fillText(`${index + 1}/${total}  ${title} • ${medrese}${suffix}`, w * 0.5, h * 0.52);

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

export class LibraryTextureBank {
  constructor() {
    this.spines = new Map();
    this.plates = new Map();
    this.pageEdgeTex = null;
  }

  getPageEdge() {
    if (!this.pageEdgeTex) this.pageEdgeTex = makePageEdgeTexture();
    return this.pageEdgeTex;
  }

  _getOrPut(cache, maxSize, key, builder) {
    if (cache.has(key)) return cache.get(key);
    if (cache.size >= maxSize) {
      const oldestKey = cache.keys().next().value;
      const old = cache.get(oldestKey);
      cache.delete(oldestKey);
      old?.dispose();
    }
    const tex = builder();
    cache.set(key, tex);
    return tex;
  }

  getSpine(shelf, book) {
    const key = `${shelf.packId}:${book.sessionIndex}:${book.earnedStars}:${book.unlocked ? 1 : 0}:${book.isCurrent ? 1 : 0}:${shelf.accentHex}`;
    return this._getOrPut(this.spines, MAX_SPINE_TEX, key, () => makeBookSpineTexture(shelf, book));
  }

  getPlate(shelf, index, total) {
    const key = `${shelf.packId}:${index}:${total}:${shelf.unlocked ? 1 : 0}`;
    return this._getOrPut(this.plates, MAX_PLATE_TEX, key, () => makeShelfPlateTexture(shelf, index, total));
  }
}

export function createDemoLibraryPayload() {
  const makeBooks = (packId, unlocked) =>
    Array.from({ length: 8 }, (_, i) => ({
      sessionIndex: i,
      sessionNumber: i + 1,
      sessionKey: `${packId}:${i}`,
      earnedStars: unlocked ? (i === 0 ? 3 : i === 1 ? 2 : 0) : 0,
      unlocked: unlocked && i <= 2,
      isCurrent: unlocked && i === 2,
    }));
  return {
    focusedPackId: 'rn_sozler',
    runnerBonusSeconds: 45,
    shelves: [
      { packId: 'rn_sozler', title: 'Sözler', medreseShortName: 'Karaviyyin', accentHex: '#3E8E7E', unlocked: true, price: 0, books: makeBooks('rn_sozler', true) },
      { packId: 'rn_mektubat', title: 'Mektubat', medreseShortName: 'El-Ezher', accentHex: '#2D6E7E', unlocked: true, price: 0, books: makeBooks('rn_mektubat', true) },
      { packId: 'rn_lemalar', title: "Lem'alar", medreseShortName: 'Nizamiye', accentHex: '#B3651B', unlocked: true, price: 0, books: makeBooks('rn_lemalar', true) },
      { packId: 'rn_sualar', title: 'Şuâlar', medreseShortName: 'Yağıbasan', accentHex: '#8C3B2B', unlocked: false, price: 100, books: makeBooks('rn_sualar', false) },
    ],
  };
}
