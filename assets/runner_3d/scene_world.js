import * as THREE from './vendor/three.module.min.js';

export const SEGMENT_LEN = 10;
export const SEGMENT_COUNT = 18;
export const LANE_WIDTH = 1.55;
export const LANE_X = [-LANE_WIDTH, 0, LANE_WIDTH];

function roundRect(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.quadraticCurveTo(x + w, y, x + w, y + r);
  ctx.lineTo(x + w, y + h - r);
  ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  ctx.lineTo(x + r, y + h);
  ctx.quadraticCurveTo(x, y + h, x, y + h - r);
  ctx.lineTo(x, y + r);
  ctx.quadraticCurveTo(x, y, x + r, y);
  ctx.closePath();
}

function createCobbleTextures() {
  const size = 512;
  const k = size / 1024;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d');

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const btx = bump.getContext('2d');

  const rough = document.createElement('canvas');
  rough.width = size;
  rough.height = size;
  const rtx = rough.getContext('2d');

  ctx.fillStyle = '#0e171b';
  ctx.fillRect(0, 0, size, size);
  btx.fillStyle = '#101010';
  btx.fillRect(0, 0, size, size);
  rtx.fillStyle = '#e0e0e0';
  rtx.fillRect(0, 0, size, size);

  const rows = 12;
  const rowH = size / rows;
  let seed = 4219;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 4294967296;
  };

  for (let r = 0; r < rows; r++) {
    const cols = 8;
    const colW = size / cols;
    const offset = (r % 2) * (colW * 0.5);
    for (let c = -1; c <= cols; c++) {
      const jitterW = (rand() - 0.5) * 10 * k;
      const x = c * colW + offset + 5 * k + jitterW * 0.3;
      const y = r * rowH + 5 * k;
      const w = colW - 10 * k;
      const h = rowH - 10 * k;
      const tone = rand();
      const warmShift = rand() > 0.68 ? 14 : 0;
      const red = Math.round(44 + tone * 34 + warmShift);
      const green = Math.round(56 + tone * 32 + warmShift * 0.65);
      const blue = Math.round(62 + tone * 28);

      ctx.fillStyle = `rgb(${red},${green},${blue})`;
      roundRect(ctx, x, y, w, h, 14 * k);
      ctx.fill();

      // Subtle bevel highlight & dark worn edge
      ctx.strokeStyle = 'rgba(255, 224, 175, 0.10)';
      ctx.lineWidth = Math.max(1, 3 * k);
      ctx.stroke();

      const lum = Math.round(150 + tone * 95);
      btx.fillStyle = `rgb(${lum},${lum},${lum})`;
      roundRect(btx, x, y, w, h, 14 * k);
      btx.fill();

      // Wet sheen variation across stones so lantern lights gleam naturally
      const wet = Math.round(80 + tone * 115);
      rtx.fillStyle = `rgb(${wet},${wet},${wet})`;
      roundRect(rtx, x, y, w, h, 14 * k);
      rtx.fill();
    }
  }

  // Center sandstone ceremonial runner flagstones & brass-gold inlaid medallions
  ctx.fillStyle = 'rgba(182, 162, 128, 0.12)';
  ctx.fillRect(Math.round(size * 0.34), 0, Math.round(size * 0.32), size);
  ctx.strokeStyle = 'rgba(242, 185, 75, 0.24)';
  ctx.lineWidth = Math.max(1, 3 * k);
  for (let m = 0; m < 4; m++) {
    const my = m * (size / 4) + size / 8;
    const mx = size / 2;
    ctx.beginPath();
    ctx.moveTo(mx, my - 22 * k);
    ctx.lineTo(mx + 22 * k, my);
    ctx.lineTo(mx, my + 22 * k);
    ctx.lineTo(mx - 22 * k, my);
    ctx.closePath();
    ctx.stroke();
  }

  // Carved stone edge curbstones
  ctx.fillStyle = '#5a5346';
  ctx.fillRect(0, 0, Math.round(26 * k), size);
  ctx.fillRect(size - Math.round(26 * k), 0, Math.round(26 * k), size);

  const map = new THREE.CanvasTexture(albedo);
  map.wrapS = THREE.RepeatWrapping;
  map.wrapT = THREE.RepeatWrapping;
  map.repeat.set(1, 2);
  map.anisotropy = 4;
  map.colorSpace = THREE.SRGBColorSpace;

  const bumpMap = new THREE.CanvasTexture(bump);
  bumpMap.wrapS = THREE.RepeatWrapping;
  bumpMap.wrapT = THREE.RepeatWrapping;
  bumpMap.repeat.set(1, 2);

  const roughnessMap = new THREE.CanvasTexture(rough);
  roughnessMap.wrapS = THREE.RepeatWrapping;
  roughnessMap.wrapT = THREE.RepeatWrapping;
  roughnessMap.repeat.set(1, 2);

  return { map, bumpMap, roughnessMap };
}

function createSandstoneTexture() {
  const size = 512;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#4c4f4c';
  ctx.fillRect(0, 0, size, size);

  let s = 909;
  const rand = () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
  for (let r = 0; r < 8; r++) {
    const off = (r % 2) * 64;
    for (let c = -1; c < 4; c++) {
      const v = rand();
      const base = Math.round(78 + v * 30);
      ctx.fillStyle = `rgb(${base + 12}, ${base + 8}, ${base - 4})`;
      ctx.fillRect(c * 128 + off + 3, r * 64 + 3, 122, 58);
    }
  }
  const tex = new THREE.CanvasTexture(canvas);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(0.25, 0.25);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

function createGlowTexture(
  innerRgba = 'rgba(255, 228, 150, 1)',
  midRgba = 'rgba(255, 162, 52, 0.42)',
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

function createSkyTexture() {
  const w = 1024;
  const h = 512;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');
  const grad = ctx.createLinearGradient(0, 0, 0, h);
  grad.addColorStop(0.0, '#07141b');
  grad.addColorStop(0.38, '#0f2a35');
  grad.addColorStop(0.62, '#1c4754');
  grad.addColorStop(0.76, '#2b5f6c');
  grad.addColorStop(0.88, '#173742');
  grad.addColorStop(1.0, '#091a21');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, w, h);

  // Soft painterly twilight storm clouds
  let s = 1777;
  const rnd = () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
  for (let i = 0; i < 42; i++) {
    const cx = rnd() * w;
    const cy = 120 + rnd() * 210;
    const rx = 90 + rnd() * 180;
    const ry = 22 + rnd() * 44;
    const g = ctx.createRadialGradient(cx, cy, 4, cx, cy, rx);
    const bright = rnd() > 0.45 ? '88, 152, 165' : '12, 32, 42';
    g.addColorStop(0, `rgba(${bright}, ${0.09 + rnd() * 0.14})`);
    g.addColorStop(1, 'rgba(15, 42, 53, 0)');
    ctx.fillStyle = g;
    ctx.save();
    ctx.translate(cx, cy);
    ctx.scale(1, ry / rx);
    ctx.beginPath();
    ctx.arc(0, 0, rx, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  for (let i = 0; i < 120; i++) {
    const x = rnd() * w;
    const y = rnd() * 210;
    ctx.fillStyle = `rgba(246, 236, 205, ${0.14 + rnd() * 0.32})`;
    ctx.beginPath();
    ctx.arc(x, y, 0.35 + rnd() * 0.45, 0, Math.PI * 2);
    ctx.fill();
  }

  // Soft twilight crescent moon above horizon right
  const mx = w * 0.63;
  const my = h * 0.27;
  const moonGlow = ctx.createRadialGradient(mx, my, 4, mx, my, 46);
  moonGlow.addColorStop(0, 'rgba(255, 232, 175, 0.42)');
  moonGlow.addColorStop(1, 'rgba(15, 42, 53, 0)');
  ctx.fillStyle = moonGlow;
  ctx.beginPath();
  ctx.arc(mx, my, 46, 0, Math.PI * 2);
  ctx.fill();

  ctx.fillStyle = '#f8e6be';
  ctx.beginPath();
  ctx.arc(mx, my, 12, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#0e2833';
  ctx.beginPath();
  ctx.arc(mx + 5, my - 3, 10.5, 0, Math.PI * 2);
  ctx.fill();

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

function createOverheadPortalGeometry() {
  const shape = new THREE.Shape();
  shape.moveTo(-4.1, 4.3);
  shape.lineTo(-4.1, 7.2);
  shape.lineTo(4.1, 7.2);
  shape.lineTo(4.1, 4.3);
  shape.lineTo(3.25, 4.3);
  shape.quadraticCurveTo(3.1, 5.95, 0, 6.45);
  shape.quadraticCurveTo(-3.1, 5.95, -3.25, 4.3);
  shape.closePath();
  const geo = new THREE.ExtrudeGeometry(shape, {
    depth: 0.72,
    bevelEnabled: true,
    bevelThickness: 0.06,
    bevelSize: 0.05,
    bevelSegments: 2,
    curveSegments: 10,
  });
  geo.translate(0, 0, -0.36);
  return geo;
}

function createLeftViaductArchGeometry() {
  const shape = new THREE.Shape();
  // Spans z = -5 .. +5 along local X before rotating into place along the road edge
  shape.moveTo(-5.0, 0);
  shape.lineTo(-5.0, 5.4);
  shape.lineTo(5.0, 5.4);
  shape.lineTo(5.0, 0);
  shape.lineTo(3.45, 0);
  shape.lineTo(3.45, 2.35);
  shape.absarc(0, 2.35, 3.45, 0, Math.PI, false);
  shape.lineTo(-3.45, 0);
  shape.closePath();

  const geo = new THREE.ExtrudeGeometry(shape, {
    depth: 0.75,
    bevelEnabled: true,
    bevelThickness: 0.08,
    bevelSize: 0.06,
    bevelSegments: 2,
    curveSegments: 12,
  });
  geo.rotateY(Math.PI * 0.5);
  return geo;
}

export function rawCurveX(worldDist) {
  return Math.sin(worldDist * 0.022) * 4.1 + Math.cos(worldDist * 0.011) * 2.2;
}

export function createWorldEnvironment(scene) {
  scene.background = new THREE.Color(0x0b2129);
  scene.fog = new THREE.FogExp2(0x132f3a, 0.011);

  const skyMat = new THREE.MeshBasicMaterial({
    map: createSkyTexture(),
    side: THREE.BackSide,
    depthWrite: false,
    fog: false,
  });
  const skyDome = new THREE.Mesh(new THREE.SphereGeometry(190, 24, 16), skyMat);
  scene.add(skyDome);

  const hemiLight = new THREE.HemisphereLight(0x7ac5d6, 0x182a33, 1.35);
  scene.add(hemiLight);

  const moonLight = new THREE.DirectionalLight(0xdaf2ff, 1.05);
  moonLight.position.set(-14, 28, -12);
  scene.add(moonLight);

  const warmHeroRim = new THREE.DirectionalLight(0xffbb66, 1.15);
  warmHeroRim.position.set(12, 11, 14);
  scene.add(warmHeroRim);

  const lanternLights = [];
  for (let i = 0; i < 4; i++) {
    const p = new THREE.PointLight(0xffa438, 28, 19, 1.45);
    scene.add(p);
    lanternLights.push(p);
  }

  const cobble = createCobbleTextures();
  const sandstoneTex = createSandstoneTexture();
  const glowTex = createGlowTexture();

  const roadMat = new THREE.MeshStandardMaterial({
    map: cobble.map,
    bumpMap: cobble.bumpMap,
    bumpScale: 0.24,
    roughnessMap: cobble.roughnessMap,
    roughness: 0.85,
    metalness: 0.16,
  });

  const stoneArchMat = new THREE.MeshStandardMaterial({
    map: sandstoneTex,
    color: 0xe6d4b8,
    roughness: 0.78,
    metalness: 0.06,
  });

  const trimStoneMat = new THREE.MeshStandardMaterial({
    color: 0xc8b292,
    roughness: 0.7,
    metalness: 0.08,
  });

  const canyonMat = new THREE.MeshStandardMaterial({
    color: 0x0e232b,
    roughness: 0.96,
    metalness: 0.02,
  });

  const ironMat = new THREE.MeshStandardMaterial({
    color: 0x181c20,
    roughness: 0.45,
    metalness: 0.75,
  });

  const lanternGlassMat = new THREE.MeshStandardMaterial({
    color: 0xfff3cb,
    emissive: 0xffa632,
    emissiveIntensity: 2.8,
    roughness: 0.18,
  });

  const roadGeo = new THREE.BoxGeometry(6.7, 0.72, SEGMENT_LEN + 0.4);
  const curbGeo = new THREE.BoxGeometry(0.42, 0.45, SEGMENT_LEN + 0.4);
  const rightParapetGeo = new THREE.BoxGeometry(0.46, 0.78, SEGMENT_LEN + 0.4);
  const rightPierGeo = new THREE.BoxGeometry(0.68, 2.55, 0.85);
  const leftArchGeo = createLeftViaductArchGeometry();
  const leftTopCorniceGeo = new THREE.BoxGeometry(1.05, 0.35, SEGMENT_LEN + 0.4);
  const underPierGeo = new THREE.BoxGeometry(0.95, 11.0, 1.45);
  const canyonRockGeo = new THREE.ConeGeometry(9.5, 28, 6);
  const lanternBodyGeo = new THREE.CylinderGeometry(0.19, 0.14, 0.46, 6);
  const lanternCapGeo = new THREE.ConeGeometry(0.25, 0.22, 6);
  const overheadPortalGeo = createOverheadPortalGeometry();
  const merlonGeo = new THREE.BoxGeometry(0.48, 0.46, 1.15);
  const bannerGeo = new THREE.PlaneGeometry(0.68, 1.25);
  const poleGeo = new THREE.CylinderGeometry(0.035, 0.04, 2.1, 6);
  const lightConeGeo = new THREE.ConeGeometry(1.15, 2.3, 8, 1, true);
  const bannerMat = new THREE.MeshStandardMaterial({
    color: 0x165e55,
    emissive: 0x0a2e29,
    roughness: 0.75,
    side: THREE.DoubleSide,
  });
  const bannerTrimMat = new THREE.MeshStandardMaterial({
    color: 0xf2b94b,
    emissive: 0x5c3800,
    roughness: 0.4,
    metalness: 0.65,
  });
  const coneMat = new THREE.MeshBasicMaterial({
    color: 0xffb854,
    transparent: true,
    opacity: 0.11,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    side: THREE.DoubleSide,
  });
  const glowSpriteMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffb64c,
    transparent: true,
    opacity: 0.88,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });

  const segments = [];
  const banners = [];
  for (let i = 0; i < SEGMENT_COUNT; i++) {
    const seg = new THREE.Group();
    const lanternPositions = [];

    const road = new THREE.Mesh(roadGeo, roadMat);
    road.position.y = -0.36;
    seg.add(road);

    for (const side of [-1, 1]) {
      const curb = new THREE.Mesh(curbGeo, trimStoneMat);
      curb.position.set(side * 3.45, 0.12, 0);
      seg.add(curb);

      const underPier = new THREE.Mesh(underPierGeo, stoneArchMat);
      underPier.position.set(side * 3.35, -5.8, 0);
      seg.add(underPier);
    }

    // Left Side: Monumental Carved Seljuk Open Stone Arcade + Hanging Lantern
    const leftArch = new THREE.Mesh(leftArchGeo, stoneArchMat);
    leftArch.position.set(-4.05, 0, 0);
    seg.add(leftArch);

    const leftCornice = new THREE.Mesh(leftTopCorniceGeo, trimStoneMat);
    leftCornice.position.set(-3.7, 5.48, 0);
    seg.add(leftCornice);

    const addLantern = (lx, ly, bracketSign) => {
      const arm = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.09, 0.09), ironMat);
      arm.position.set(lx + bracketSign * 0.22, ly + 0.28, 0);
      seg.add(arm);

      const lBody = new THREE.Mesh(lanternBodyGeo, lanternGlassMat);
      lBody.position.set(lx, ly, 0);
      seg.add(lBody);

      const lCap = new THREE.Mesh(lanternCapGeo, ironMat);
      lCap.position.set(lx, ly + 0.31, 0);
      seg.add(lCap);

      const halo = new THREE.Sprite(glowSpriteMat);
      halo.position.set(lx, ly, 0);
      halo.scale.set(2.3, 2.3, 1);
      seg.add(halo);

      const cone = new THREE.Mesh(lightConeGeo, coneMat);
      cone.position.set(lx, ly - 1.12, 0);
      seg.add(cone);

      lanternPositions.push(new THREE.Vector3(lx, ly, 0));
    };

    // Left pier lantern positioned cleanly between adjacent arches (z = 4.6)
    const lxL = -3.12;
    const lyL = 2.45;
    addLantern(lxL, lyL, -1);

    // Overhead carved Seljuk archway portal with hanging central lantern every 40m
    if (i % 4 === 0) {
      const portalArch = new THREE.Mesh(overheadPortalGeo, stoneArchMat);
      seg.add(portalArch);

      const portalCap = new THREE.Mesh(new THREE.BoxGeometry(8.5, 0.34, 0.9), trimStoneMat);
      portalCap.position.set(0, 7.25, 0);
      seg.add(portalCap);

      const chain = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 1.0, 5), ironMat);
      chain.position.set(0, 5.95, 0);
      seg.add(chain);

      const centerBody = new THREE.Mesh(lanternBodyGeo, lanternGlassMat);
      centerBody.position.set(0, 5.25, 0);
      seg.add(centerBody);

      const centerHalo = new THREE.Sprite(glowSpriteMat);
      centerHalo.position.set(0, 5.25, 0);
      centerHalo.scale.set(2.5, 2.5, 1);
      seg.add(centerHalo);
      lanternPositions.push(new THREE.Vector3(0, 5.25, 0));
    }

    // Right Side: Crenellated open stone parapet + Spaced Lantern Pier + Fluttering Banners
    const rightWall = new THREE.Mesh(rightParapetGeo, stoneArchMat);
    rightWall.position.set(3.52, 0.4, 0);
    seg.add(rightWall);

    for (let m = -3; m <= 3; m += 3) {
      const merlon = new THREE.Mesh(merlonGeo, trimStoneMat);
      merlon.position.set(3.52, 1.0, m);
      seg.add(merlon);
    }

    if (i % 2 === 0) {
      const rPier = new THREE.Mesh(rightPierGeo, stoneArchMat);
      rPier.position.set(3.55, 1.28, 0);
      seg.add(rPier);
      addLantern(3.05, 2.15, 1);

      const pole = new THREE.Mesh(poleGeo, ironMat);
      pole.position.set(3.65, 3.3, 0);
      seg.add(pole);

      const bMesh = new THREE.Mesh(bannerGeo, bannerMat);
      bMesh.position.set(3.26, 3.65, 0);
      bMesh.rotation.y = Math.PI * 0.5;
      seg.add(bMesh);
      banners.push({ mesh: bMesh, phase: i * 0.9 });

      const bBar = new THREE.Mesh(new THREE.BoxGeometry(0.76, 0.08, 0.08), bannerTrimMat);
      bBar.position.set(3.32, 4.28, 0);
      bBar.rotation.y = Math.PI * 0.5;
      seg.add(bBar);
    }

    // Distant jagged canyon cliffs framing both sides deeply in mist
    const cliffL = new THREE.Mesh(canyonRockGeo, canyonMat);
    cliffL.position.set(-22 - (i % 3) * 3.5, -2 + (i % 2) * 3.5, 0);
    cliffL.rotation.y = i * 0.8;
    seg.add(cliffL);

    const cliffR = new THREE.Mesh(canyonRockGeo, canyonMat);
    cliffR.position.set(20 + (i % 3) * 4.2, -3 + (i % 2) * 4.0, 0);
    cliffR.rotation.y = i * 1.1;
    seg.add(cliffR);

    seg.userData.lanternOffsets = lanternPositions;
    scene.add(seg);
    segments.push(seg);
  }

  // Atmospheric motes removed to avoid WebGL gl_PointSize square artifacts;
  // sky stars and warm lantern halos provide depth cleanly.

  const gate = createMedreseGate(glowTex, sandstoneTex);
  gate.visible = false;
  scene.add(gate);

  return {
    segments,
    gate,
    lanternLights,
    glowTex,
    sandstoneTex,
    update(totalDist, nowSec = 0) {
      const baseAnchor = rawCurveX(totalDist);
      const baseIndex = Math.floor(totalDist / SEGMENT_LEN);
      const lanternCandidates = [];

      for (let i = 0; i < segments.length; i++) {
        const segIdx = baseIndex - 1 + i;
        const segWorldDist = segIdx * SEGMENT_LEN;
        const localZ = totalDist - segWorldDist;
        const curveX = rawCurveX(segWorldDist) - baseAnchor;
        const nextCurveX = rawCurveX(segWorldDist + SEGMENT_LEN) - baseAnchor;
        const yaw = Math.atan2(curveX - nextCurveX, SEGMENT_LEN);

        const seg = segments[i];
        seg.position.set(curveX, 0, localZ);
        seg.rotation.y = yaw;

        if (localZ < 6 && localZ > -44) {
          for (const offset of seg.userData.lanternOffsets) {
            const worldPos = offset
              .clone()
              .applyAxisAngle(new THREE.Vector3(0, 1, 0), yaw)
              .add(seg.position);
            lanternCandidates.push(worldPos);
          }
        }
      }

      lanternCandidates.sort((a, b) => Math.abs(a.z + 6) - Math.abs(b.z + 6));
      for (let i = 0; i < lanternLights.length; i++) {
        if (i < lanternCandidates.length) {
          lanternLights[i].position.copy(lanternCandidates[i]);
          lanternLights[i].visible = true;
        } else {
          lanternLights[i].visible = false;
        }
      }

      for (const b of banners) {
        b.mesh.rotation.z = Math.sin(nowSec * 3.6 + b.phase) * 0.14;
      }
      skyDome.position.set(0, 0, 0);
    },
  };
}

function createMedreseGate(glowTex, sandstoneTex) {
  const g = new THREE.Group();

  const facadeMat = new THREE.MeshStandardMaterial({
    map: sandstoneTex,
    color: 0xf0dfc2,
    roughness: 0.68,
    metalness: 0.1,
  });
  const goldTrimMat = new THREE.MeshStandardMaterial({
    color: 0xf4bf55,
    emissive: 0x7a4a00,
    roughness: 0.28,
    metalness: 0.82,
  });
  const domeMat = new THREE.MeshStandardMaterial({
    color: 0x1b5968,
    emissive: 0x0b2c35,
    roughness: 0.36,
    metalness: 0.38,
  });
  const portalGlowMat = new THREE.MeshBasicMaterial({
    color: 0xffd57c,
    side: THREE.DoubleSide,
    fog: false,
  });

  // Ornate Seljuk pointed-arch Pishtaq carved via ExtrudeGeometry
  const gateShape = new THREE.Shape();
  gateShape.moveTo(-4.8, 0);
  gateShape.lineTo(-4.8, 8.6);
  gateShape.lineTo(4.8, 8.6);
  gateShape.lineTo(4.8, 0);
  gateShape.lineTo(2.45, 0);
  gateShape.lineTo(2.45, 3.3);
  gateShape.quadraticCurveTo(2.45, 5.4, 0, 6.45);
  gateShape.quadraticCurveTo(-2.45, 5.4, -2.45, 3.3);
  gateShape.lineTo(-2.45, 0);
  gateShape.closePath();

  const pishtaqGeo = new THREE.ExtrudeGeometry(gateShape, {
    depth: 2.1,
    bevelEnabled: true,
    bevelThickness: 0.12,
    bevelSize: 0.1,
    bevelSegments: 2,
    curveSegments: 14,
  });
  pishtaqGeo.translate(0, 0, -1.05);
  const pishtaq = new THREE.Mesh(pishtaqGeo, facadeMat);
  g.add(pishtaq);

  // Flanking lower side wings with mini domes
  for (const side of [-1, 1]) {
    const wing = new THREE.Mesh(new THREE.BoxGeometry(5.6, 5.8, 2.2), facadeMat);
    wing.position.set(side * 7.2, 2.9, -0.4);
    g.add(wing);

    const sideDome = new THREE.Mesh(
      new THREE.SphereGeometry(1.35, 18, 12, 0, Math.PI * 2, 0, Math.PI * 0.56),
      domeMat,
    );
    sideDome.position.set(side * 7.2, 5.8, -0.4);
    g.add(sideDome);

    const lantern = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: glowTex,
        color: 0xffca60,
        transparent: true,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
        fog: false,
      }),
    );
    lantern.position.set(side * 2.8, 4.2, 1.35);
    lantern.scale.set(2.9, 2.9, 1);
    g.add(lantern);
  }

  // Decorative gold pishtaq crown molding
  const crownTrim = new THREE.Mesh(new THREE.BoxGeometry(9.9, 0.3, 2.4), goldTrimMat);
  crownTrim.position.set(0, 8.72, 0);
  g.add(crownTrim);

  // Drum supporting main ribbed dome with 8 illuminated warm windows
  const drum = new THREE.Mesh(new THREE.CylinderGeometry(2.35, 2.45, 1.35, 16), facadeMat);
  drum.position.set(0, 9.4, -0.2);
  g.add(drum);

  for (let w = 0; w < 8; w++) {
    const ang = (w / 8) * Math.PI * 2;
    const win = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.65, 0.14), portalGlowMat);
    win.position.set(Math.sin(ang) * 2.38, 9.4, -0.2 + Math.cos(ang) * 2.38);
    win.rotation.y = ang;
    g.add(win);
  }

  // Grand central dome & golden alem spire
  const mainDome = new THREE.Mesh(
    new THREE.SphereGeometry(2.4, 24, 16, 0, Math.PI * 2, 0, Math.PI * 0.56),
    domeMat,
  );
  mainDome.position.set(0, 10.05, -0.2);
  g.add(mainDome);

  const finial = new THREE.Mesh(new THREE.ConeGeometry(0.18, 1.15, 10), goldTrimMat);
  finial.position.set(0, 12.85, -0.2);
  g.add(finial);

  // Warm illuminated doorway backing
  const portal = new THREE.Mesh(new THREE.PlaneGeometry(5.1, 6.6), portalGlowMat);
  portal.position.set(0, 3.25, -0.65);
  g.add(portal);

  const gateLight = new THREE.PointLight(0xffcb68, 34, 30, 1.35);
  gateLight.position.set(0, 4.3, 2.6);
  g.add(gateLight);

  return g;
}
