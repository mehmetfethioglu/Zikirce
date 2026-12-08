import * as THREE from './vendor/three.module.min.js';

function createCarpetTexture() {
  const w = 256;
  const h = 512;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  ctx.fillStyle = '#163c48';
  ctx.fillRect(0, 0, w, h);

  // Outer & inner Seljuk gold borders
  ctx.strokeStyle = '#e8b856';
  ctx.lineWidth = 10;
  ctx.strokeRect(12, 12, w - 24, h - 24);
  ctx.strokeStyle = '#cbb38d';
  ctx.lineWidth = 6;
  ctx.strokeRect(26, 26, w - 52, h - 52);

  // Geometric octagonal medallions down the runner
  for (let y = 96; y <= h - 96; y += 108) {
    ctx.save();
    ctx.translate(w * 0.5, y);
    ctx.rotate(Math.PI / 4);
    ctx.fillStyle = '#205462';
    ctx.fillRect(-34, -34, 68, 68);
    ctx.strokeStyle = '#f2c66a';
    ctx.lineWidth = 3;
    ctx.strokeRect(-34, -34, 68, 68);
    ctx.rotate(Math.PI / 4);
    ctx.fillStyle = '#8c3b30';
    ctx.fillRect(-20, -20, 40, 40);
    ctx.strokeStyle = '#f5e5c2';
    ctx.lineWidth = 2;
    ctx.strokeRect(-20, -20, 40, 40);
    ctx.restore();
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

function createWoodTexture() {
  const size = 256;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#8a5b35';
  ctx.fillRect(0, 0, size, size);

  for (let i = 0; i < 64; i++) {
    const y = (i / 64) * size;
    ctx.fillStyle = i % 2 === 0 ? 'rgba(42, 22, 10, 0.16)' : 'rgba(196, 148, 96, 0.16)';
    ctx.fillRect(0, y, size, 2);
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

/**
 * Builds a domed Seljuk Medrese library hall matching the Runner twilight stone world.
 */
export function createMedreseHallRoom(glowTex, sandstoneTex) {
  const group = new THREE.Group();

  const carpetTex = createCarpetTexture();
  const woodTex = createWoodTexture();

  const stoneMat = new THREE.MeshStandardMaterial({
    color: 0xdcc8a6,
    map: sandstoneTex,
    roughness: 0.78,
    metalness: 0.06,
  });
  const archTrimMat = new THREE.MeshStandardMaterial({
    color: 0xc89b4b,
    roughness: 0.42,
    metalness: 0.62,
  });
  const woodMat = new THREE.MeshStandardMaterial({
    color: 0xb88454,
    map: woodTex,
    roughness: 0.64,
    metalness: 0.08,
  });
  const alcoveBackMat = new THREE.MeshStandardMaterial({
    map: sandstoneTex,
    color: 0xcfb996,
    roughness: 0.80,
    metalness: 0.05,
  });
  const darkWoodMat = new THREE.MeshStandardMaterial({
    color: 0x6b4528,
    map: woodTex,
    roughness: 0.76,
    metalness: 0.06,
  });
  const ironMat = new THREE.MeshStandardMaterial({
    color: 0x181c20,
    roughness: 0.45,
    metalness: 0.75,
  });
  const lanternGlassMat = new THREE.MeshStandardMaterial({
    color: 0xfff3cc,
    emissive: 0xffc864,
    emissiveIntensity: 1.35,
    roughness: 0.2,
  });

  // Floor & central Seljuk runner carpet
  const floor = new THREE.Mesh(
    new THREE.PlaneGeometry(12.5, 14.5),
    new THREE.MeshStandardMaterial({
      color: 0x2d444e,
      map: sandstoneTex,
      roughness: 0.84,
      metalness: 0.10,
    }),
  );
  floor.rotation.x = -Math.PI * 0.5;
  floor.position.set(0, 0, 0.8);
  group.add(floor);

  const carpet = new THREE.Mesh(
    new THREE.PlaneGeometry(2.7, 6.4),
    new THREE.MeshStandardMaterial({
      map: carpetTex,
      roughness: 0.94,
      metalness: 0.02,
    }),
  );
  carpet.rotation.x = -Math.PI * 0.5;
  carpet.position.set(0, 0.012, 1.35);
  group.add(carpet);

  // Back wall, side stone walls & overhead twilight dome
  const backWall = new THREE.Mesh(new THREE.BoxGeometry(10.8, 7.6, 0.4), stoneMat);
  backWall.position.set(0, 3.8, -2.55);
  group.add(backWall);

  for (const side of [-1, 1]) {
    const sideWall = new THREE.Mesh(new THREE.BoxGeometry(0.4, 7.6, 12.5), stoneMat);
    sideWall.position.set(side * 4.5, 3.8, 1.8);
    group.add(sideWall);

    // Carved stone pillars framing the grand bookcase bay
    const pillar = new THREE.Mesh(new THREE.BoxGeometry(0.46, 5.4, 0.46), stoneMat);
    pillar.position.set(side * 2.25, 2.7, -1.78);
    group.add(pillar);

    const band = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.16, 0.54), archTrimMat);
    band.position.set(side * 2.25, 4.35, -1.78);
    group.add(band);
  }

  const dome = new THREE.Mesh(
    new THREE.SphereGeometry(7.2, 24, 14, 0, Math.PI * 2, 0, Math.PI * 0.5),
    new THREE.MeshStandardMaterial({
      color: 0x163845,
      roughness: 0.85,
      metalness: 0.08,
      side: THREE.BackSide,
    }),
  );
  dome.position.set(0, 4.2, 0.2);
  group.add(dome);

  // Crown arch over bookshelf alcove
  const crownArch = new THREE.Mesh(
    new THREE.TorusGeometry(2.22, 0.18, 10, 28, Math.PI),
    stoneMat,
  );
  crownArch.position.set(0, 4.35, -1.78);
  group.add(crownArch);

  // Dynamic stained-glass clerestory windows tinted by focused Eser accent
  const stainedGlassMats = [];
  for (const xPos of [-3.35, 3.35]) {
    const mat = new THREE.MeshStandardMaterial({
      color: 0x3e8e7e,
      emissive: 0x2c6e62,
      emissiveIntensity: 1.25,
      roughness: 0.3,
    });
    stainedGlassMats.push(mat);
    const pane = new THREE.Mesh(new THREE.PlaneGeometry(0.95, 2.1), mat);
    pane.position.set(xPos, 3.8, -2.32);
    group.add(pane);

    const frame = new THREE.Mesh(new THREE.BoxGeometry(1.1, 2.25, 0.12), darkWoodMat);
    frame.position.set(xPos, 3.8, -2.36);
    group.add(frame);
  }

  // Grand Bookshelf Cabinet framing 3 visible shelves centered at y = 2.05, z = -1.68
  const bookshelfAnchor = new THREE.Group();
  bookshelfAnchor.position.set(0, 0, -1.68);
  group.add(bookshelfAnchor);

  const cabinetBack = new THREE.Mesh(new THREE.BoxGeometry(3.75, 4.55, 0.12), alcoveBackMat);
  cabinetBack.position.set(0, 2.35, -0.26);
  bookshelfAnchor.add(cabinetBack);

  for (const sx of [-1.86, 1.86]) {
    const upright = new THREE.Mesh(new THREE.BoxGeometry(0.18, 4.75, 0.62), woodMat);
    upright.position.set(sx, 2.38, 0.02);
    bookshelfAnchor.add(upright);
  }
  const cornice = new THREE.Mesh(new THREE.BoxGeometry(4.04, 0.24, 0.72), woodMat);
  cornice.position.set(0, 4.72, 0.04);
  bookshelfAnchor.add(cornice);

  const brassFinial = new THREE.Mesh(new THREE.BoxGeometry(3.96, 0.06, 0.74), archTrimMat);
  brassFinial.position.set(0, 4.58, 0.05);
  bookshelfAnchor.add(brassFinial);

  const plinth = new THREE.Mesh(new THREE.BoxGeometry(4.0, 0.28, 0.7), darkWoodMat);
  plinth.position.set(0, 0.14, 0.04);
  bookshelfAnchor.add(plinth);

  // Room lights & Runner-style wrought-iron + warm amber hanging lanterns
  const hemi = new THREE.HemisphereLight(0x88cde0, 0x243840, 1.45);
  group.add(hemi);

  const keyLight = new THREE.DirectionalLight(0xffd28e, 1.45);
  keyLight.position.set(2.2, 5.4, 5.8);
  group.add(keyLight);

  const fillLight = new THREE.DirectionalLight(0xdaf2ff, 0.95);
  fillLight.position.set(-3.2, 4.0, 5.0);
  group.add(fillLight);

  const shelfWarmLight = new THREE.PointLight(0xffb454, 3.6, 12.0, 1.2);
  shelfWarmLight.position.set(-1.35, 2.55, 0.75);
  const shelfWarmRight = new THREE.PointLight(0xffb454, 3.6, 12.0, 1.2);
  shelfWarmRight.position.set(1.35, 2.55, 0.75);
  group.add(shelfWarmLight, shelfWarmRight);

  const accentLight = new THREE.PointLight(0x3e8e7e, 1.2, 9.0, 1.4);
  accentLight.position.set(0, 4.4, -0.9);
  group.add(accentLight);

  const lanterns = [];
  for (const lx of [-1.58, 1.58]) {
    const chain = new THREE.Mesh(
      new THREE.CylinderGeometry(0.018, 0.018, 1.35, 6),
      ironMat,
    );
    chain.position.set(lx, 4.45, -0.78);
    group.add(chain);

    const cap = new THREE.Mesh(
      new THREE.ConeGeometry(0.14, 0.12, 8),
      ironMat,
    );
    cap.position.set(lx, 3.84, -0.78);
    group.add(cap);

    const lamp = new THREE.Mesh(
      new THREE.CylinderGeometry(0.09, 0.07, 0.22, 8),
      lanternGlassMat,
    );
    lamp.position.set(lx, 3.68, -0.78);
    group.add(lamp);

    const halo = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: glowTex,
        color: 0xffc764,
        transparent: true,
        opacity: 0.78,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    halo.position.set(lx, 3.68, -0.76);
    halo.scale.set(1.35, 1.35, 1);
    group.add(halo);
    lanterns.push({ halo, phaseOffset: lx * 1.4 });
  }

  const tmpColor = new THREE.Color();
  const setAccentColor = (hex) => {
    try {
      tmpColor.set(hex || '#3E8E7E');
      accentLight.color.copy(tmpColor);
      for (const m of stainedGlassMats) {
        m.color.copy(tmpColor);
        m.emissive.copy(tmpColor);
      }
    } catch (_) {}
  };

  return {
    group,
    bookshelfAnchor,
    lanterns,
    shelfWarmLight,
    halilStartPos: new THREE.Vector3(-0.18, 0.01, 2.45),
    halilStandPos: new THREE.Vector3(-0.78, 0.01, 0.12),
    setAccentColor,
    dispose() {
      carpetTex.dispose();
      woodTex.dispose();
    },
  };
}
