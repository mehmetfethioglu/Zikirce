import * as THREE from './vendor/three.module.min.js';

function makeRng(seedStart) {
  let seed = seedStart >>> 0;
  return () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 4294967296;
  };
}

export function drawSeljukStar(ctx, cx, cy, outerR, innerR, points = 8) {
  ctx.beginPath();
  const step = Math.PI / points;
  for (let i = 0; i < points * 2; i++) {
    const r = i % 2 === 0 ? outerR : innerR;
    const a = i * step - Math.PI * 0.5;
    const x = cx + Math.cos(a) * r;
    const y = cy + Math.sin(a) * r;
    if (i === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  }
  ctx.closePath();
}

export function createSkyTexture() {
  const w = 1024;
  const h = 512;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  const grad = ctx.createLinearGradient(0, 0, 0, h);
  grad.addColorStop(0.0, '#133142');
  grad.addColorStop(0.32, '#27576a');
  grad.addColorStop(0.55, '#687f80');
  grad.addColorStop(0.70, '#c89260');
  grad.addColorStop(0.80, '#f0bd76');
  grad.addColorStop(0.92, '#be8c5f');
  grad.addColorStop(1.0, '#3e4e52');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, w, h);

  const rnd = makeRng(1777);
  for (let i = 0; i < 36; i++) {
    const cx = rnd() * w;
    const cy = 120 + rnd() * 210;
    const rx = 95 + rnd() * 170;
    const ry = 20 + rnd() * 36;
    const g = ctx.createRadialGradient(cx, cy, 4, cx, cy, rx);
    const tint = rnd() > 0.42 ? '248, 206, 148' : '90, 145, 160';
    g.addColorStop(0, `rgba(${tint}, ${0.08 + rnd() * 0.12})`);
    g.addColorStop(1, 'rgba(39, 87, 106, 0)');
    ctx.fillStyle = g;
    ctx.save();
    ctx.translate(cx, cy);
    ctx.scale(1, ry / rx);
    ctx.beginPath();
    ctx.arc(0, 0, rx, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  for (let i = 0; i < 95; i++) {
    const x = rnd() * w;
    const y = rnd() * 185;
    ctx.fillStyle = `rgba(255, 245, 218, ${0.14 + rnd() * 0.28})`;
    ctx.beginPath();
    ctx.arc(x, y, 0.35 + rnd() * 0.45, 0, Math.PI * 2);
    ctx.fill();
  }

  const mx = w * 0.64;
  const my = h * 0.25;
  const moonGlow = ctx.createRadialGradient(mx, my, 4, mx, my, 42);
  moonGlow.addColorStop(0, 'rgba(255, 236, 185, 0.36)');
  moonGlow.addColorStop(1, 'rgba(39, 87, 106, 0)');
  ctx.fillStyle = moonGlow;
  ctx.beginPath();
  ctx.arc(mx, my, 42, 0, Math.PI * 2);
  ctx.fill();

  ctx.fillStyle = '#faebc4';
  ctx.beginPath();
  ctx.arc(mx, my, 10, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#1b4355';
  ctx.beginPath();
  ctx.arc(mx + 4.2, my - 2.6, 8.8, 0, Math.PI * 2);
  ctx.fill();

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function createGlowTexture(
  innerRgba = 'rgba(255, 230, 158, 1)',
  midRgba = 'rgba(255, 168, 56, 0.38)',
) {
  const canvas = document.createElement('canvas');
  canvas.width = 128;
  canvas.height = 128;
  const ctx = canvas.getContext('2d');
  const grad = ctx.createRadialGradient(64, 64, 4, 64, 64, 64);
  grad.addColorStop(0.0, innerRgba);
  grad.addColorStop(0.35, midRgba);
  grad.addColorStop(1.0, 'rgba(255, 140, 30, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 128, 128);
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function createMedreseCarpetTexture() {
  const w = 256;
  const h = 512;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  ctx.fillStyle = '#2d7166';
  ctx.fillRect(0, 0, w, h);

  ctx.strokeStyle = '#e7b554';
  ctx.lineWidth = 10;
  ctx.strokeRect(12, 12, w - 24, h - 24);
  ctx.strokeStyle = '#f2e0bd';
  ctx.lineWidth = 5;
  ctx.strokeRect(25, 25, w - 50, h - 50);

  for (let y = 96; y <= h - 96; y += 108) {
    ctx.save();
    ctx.translate(w * 0.5, y);
    ctx.rotate(Math.PI / 4);
    ctx.fillStyle = '#bd5134';
    ctx.fillRect(-34, -34, 68, 68);
    ctx.strokeStyle = '#f2c86c';
    ctx.lineWidth = 3;
    ctx.strokeRect(-34, -34, 68, 68);
    ctx.rotate(Math.PI / 4);
    ctx.fillStyle = '#f2e0bd';
    ctx.fillRect(-18, -18, 36, 36);
    ctx.strokeStyle = '#2d7166';
    ctx.lineWidth = 2;
    ctx.strokeRect(-18, -18, 36, 36);
    ctx.restore();
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function createClerestoryTexture() {
  const size = 256;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d');

  ctx.fillStyle = '#ffefc2';
  ctx.fillRect(0, 0, size, size);

  ctx.strokeStyle = '#cfb288';
  ctx.lineWidth = 12;
  for (let y = 32; y < size; y += 64) {
    for (let x = 32; x < size; x += 64) {
      drawSeljukStar(ctx, x, y, 28, 15, 8);
      ctx.stroke();
    }
  }
  ctx.strokeRect(6, 6, size - 12, size - 12);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function createSunbeamTexture() {
  const w = 128;
  const h = 256;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  const vGrad = ctx.createLinearGradient(0, 0, 0, h);
  vGrad.addColorStop(0.0, 'rgba(255, 224, 152, 0.24)');
  vGrad.addColorStop(0.55, 'rgba(255, 224, 152, 0.08)');
  vGrad.addColorStop(1.0, 'rgba(255, 224, 152, 0.0)');
  ctx.fillStyle = vGrad;
  ctx.fillRect(0, 0, w, h);

  ctx.globalCompositeOperation = 'destination-in';
  const hGrad = ctx.createLinearGradient(0, 0, w, 0);
  hGrad.addColorStop(0.0, 'rgba(0,0,0,0)');
  hGrad.addColorStop(0.25, 'rgba(0,0,0,1)');
  hGrad.addColorStop(0.75, 'rgba(0,0,0,1)');
  hGrad.addColorStop(1.0, 'rgba(0,0,0,0)');
  ctx.fillStyle = hGrad;
  ctx.fillRect(0, 0, w, h);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}
