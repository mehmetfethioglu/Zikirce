import * as THREE from './vendor/three.module.min.js';
import { createGlowTexture, createSunbeamTexture } from './seljuk_sky_library_textures.js';

export { createGlowTexture, createSunbeamTexture };

const ALBEDO_SPECS = [
  ['road', './textures/seljuk_road.webp', true, false],
  ['roadNormal', './textures/seljuk_road_normal.webp', false, false],
  ['limestone', './textures/limestone_ashlar.webp', true, true],
  ['limestoneNormal', './textures/limestone_normal.webp', false, true],
  ['stoneRelief', './textures/stone_relief.webp', true, true],
  ['stoneReliefNormal', './textures/stone_relief_normal.webp', false, true],
  ['tile', './textures/turquoise_tile.webp', true, true],
  ['tileNormal', './textures/turquoise_tile_normal.webp', false, true],
  ['walnut', './textures/carved_walnut.webp', true, true],
  ['walnutNormal', './textures/carved_walnut_normal.webp', false, true],
  ['carpet', './textures/seljuk_carpet.webp', true, false],
  ['cloth', './textures/bazaar_cloth.webp', true, true],
  ['sky', './textures/dawn_sky.webp', true, false],
  ['clerestory', './textures/clerestory_lattice.webp', true, false],
];

const LIGHTMAP_SPECS = [
  ['medreseLightmap', './textures/medrese_hall_lightmap.webp'],
  ['tackapiLightmap', './textures/tackapi_gate_lightmap.webp'],
];

let _sharedBank = null;
let _loadPromise = null;

function configureTex(tex, isSrgb, repeat) {
  tex.colorSpace = isSrgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  tex.wrapS = repeat ? THREE.RepeatWrapping : THREE.ClampToEdgeWrapping;
  tex.wrapT = repeat ? THREE.RepeatWrapping : THREE.ClampToEdgeWrapping;
  tex.anisotropy = 4;
  tex.needsUpdate = true;
  return tex;
}

export async function preloadSeljukTextures() {
  if (_loadPromise) return _loadPromise;
  const loader = new THREE.TextureLoader();
  const bank = getSeljukMaterialBank();

  _loadPromise = Promise.all([
    ...ALBEDO_SPECS.map(async ([key, url, isSrgb, repeat]) => {
      const tex = await loader.loadAsync(url);
      if (key === 'road' || key === 'roadNormal') {
        configureTex(tex, isSrgb, false);
        tex.wrapT = THREE.RepeatWrapping;
      } else {
        configureTex(tex, isSrgb, repeat);
      }
      bank.textures[key] = tex;
    }),
    ...LIGHTMAP_SPECS.map(async ([key, url]) => {
      const tex = await loader.loadAsync(url);
      configureTex(tex, true, false);
      tex.flipY = false;
      tex.channel = 1;
      tex.needsUpdate = true;
      bank.textures[key] = tex;
    }),
  ]).then(() => {
    bank._bindLoadedMaps();
    return bank;
  });

  return _loadPromise;
}

function makeMatVariants(baseParams) {
  const withAO = new THREE.MeshStandardMaterial({ ...baseParams, vertexColors: true });
  const flat = new THREE.MeshStandardMaterial({ ...baseParams, vertexColors: false });
  return { withAO, flat };
}

export function getSeljukMaterialBank() {
  if (_sharedBank) return _sharedBank;

  const glowTex = createGlowTexture();
  const sunbeamTex = createSunbeamTexture();

  const variants = {
    MAT_ROAD: makeMatVariants({ color: 0xffffff, roughness: 0.92, metalness: 0.02, normalScale: new THREE.Vector2(0.75, 0.75) }),
    MAT_LIMESTONE: makeMatVariants({ color: 0xfbf4e8, roughness: 0.92, metalness: 0.02, normalScale: new THREE.Vector2(0.85, 0.85) }),
    MAT_TRIM_STONE: makeMatVariants({ color: 0xf4e8d2, roughness: 0.88, metalness: 0.03, normalScale: new THREE.Vector2(0.55, 0.55) }),
    MAT_STONE_RELIEF: makeMatVariants({ color: 0xfaf1e2, roughness: 0.90, metalness: 0.02, normalScale: new THREE.Vector2(1.05, 1.05) }),
    MAT_TURQUOISE_TILE: makeMatVariants({ color: 0xfafaf8, roughness: 0.44, metalness: 0.12, normalScale: new THREE.Vector2(0.75, 0.75) }),
    MAT_TURQUOISE_DOME: makeMatVariants({ color: 0x378c82, roughness: 0.36, metalness: 0.18 }),
    MAT_WALNUT: makeMatVariants({ color: 0xfaf0e6, roughness: 0.72, metalness: 0.04, normalScale: new THREE.Vector2(0.85, 0.85) }),
    MAT_AWNING: makeMatVariants({ color: 0xffffff, roughness: 0.88, metalness: 0.02, side: THREE.DoubleSide }),
    MAT_BRASS: makeMatVariants({ color: 0xe6b452, roughness: 0.34, metalness: 0.72 }),
    MAT_IRON: makeMatVariants({ color: 0x262a2e, roughness: 0.48, metalness: 0.74 }),
    MAT_COPPER: makeMatVariants({ color: 0x9b5634, roughness: 0.42, metalness: 0.65 }),
    MAT_HARRAN_DOME: makeMatVariants({ color: 0xe2cba6, roughness: 0.94, metalness: 0.0, normalScale: new THREE.Vector2(0.45, 0.45) }),
    MAT_CYPRESS: makeMatVariants({ color: 0x2d4e44, roughness: 0.92, metalness: 0.0 }),
    MAT_CARPET: makeMatVariants({ color: 0xffffff, roughness: 0.94, metalness: 0.02 }),
    MAT_LANTERN_GLASS: {
      withAO: new THREE.MeshStandardMaterial({ color: 0xfff3cc, emissive: 0xffc052, emissiveIntensity: 2.2, roughness: 0.22 }),
      flat: new THREE.MeshStandardMaterial({ color: 0xfff3cc, emissive: 0xffc052, emissiveIntensity: 2.2, roughness: 0.22 }),
    },
    MAT_CLERESTORY: {
      withAO: new THREE.MeshStandardMaterial({ color: 0xfff3d4, emissive: 0xffd284, emissiveIntensity: 1.05, roughness: 0.35 }),
      flat: new THREE.MeshStandardMaterial({ color: 0xfff3d4, emissive: 0xffd284, emissiveIntensity: 1.05, roughness: 0.35 }),
    },
  };

  for (const [k, pair] of Object.entries(variants)) {
    pair.withAO.name = k;
    pair.flat.name = k;
  }

  const skyMat = new THREE.MeshBasicMaterial({
    color: 0xffffff,
    side: THREE.BackSide,
    depthWrite: false,
    fog: false,
  });

  const glowSpriteMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffbc58,
    transparent: true,
    opacity: 0.65,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });

  const lightmappedClones = new Map();

  const bank = {
    textures: {},
    glowTex,
    sunbeamTex,
    skyMat,
    glowSpriteMat,
    variants,
    getMaterial(canonicalName, hasVertexColor = false) {
      const pair = variants[canonicalName] || variants.MAT_LIMESTONE;
      return hasVertexColor ? pair.withAO : pair.flat;
    },
    getLightmappedMaterial(canonicalName, { lightMapKey, lightMapIntensity = 1.6, keepVertexColors = false } = {}) {
      const resolved = variants[canonicalName] ? canonicalName : 'MAT_LIMESTONE';
      const cacheKey = `${resolved}|${lightMapKey}|${keepVertexColors ? 1 : 0}`;
      const existing = lightmappedClones.get(cacheKey);
      if (existing) {
        existing.lightMapIntensity = lightMapIntensity;
        return existing;
      }
      const pair = variants[resolved];
      const base = keepVertexColors ? pair.withAO : pair.flat;
      const cloned = base.clone();
      cloned.name = resolved;
      cloned.vertexColors = keepVertexColors;
      cloned.lightMap = bank.textures[lightMapKey] || null;
      cloned.lightMapIntensity = lightMapIntensity;
      cloned.userData.canonical = resolved;
      cloned.userData.lightMapKey = lightMapKey;
      cloned.needsUpdate = true;
      lightmappedClones.set(cacheKey, cloned);
      return cloned;
    },
    _bindLoadedMaps() {
      const t = bank.textures;
      const setPairMap = (key, map, normalMap = null) => {
        const pair = variants[key];
        if (!pair) return;
        for (const m of [pair.withAO, pair.flat]) {
          if (map) m.map = map;
          if (normalMap) m.normalMap = normalMap;
          m.needsUpdate = true;
        }
      };
      setPairMap('MAT_ROAD', t.road, t.roadNormal);
      setPairMap('MAT_LIMESTONE', t.limestone, t.limestoneNormal);
      setPairMap('MAT_TRIM_STONE', t.limestone, t.limestoneNormal);
      setPairMap('MAT_STONE_RELIEF', t.stoneRelief, t.stoneReliefNormal);
      setPairMap('MAT_HARRAN_DOME', t.limestone);
      setPairMap('MAT_TURQUOISE_TILE', t.tile, t.tileNormal);
      setPairMap('MAT_WALNUT', t.walnut, t.walnutNormal);
      setPairMap('MAT_AWNING', t.cloth);
      setPairMap('MAT_CARPET', t.carpet);
      if (t.clerestory) {
        for (const m of [variants.MAT_CLERESTORY.withAO, variants.MAT_CLERESTORY.flat]) {
          m.map = t.clerestory;
          m.emissiveMap = t.clerestory;
          m.needsUpdate = true;
        }
      }
      if (t.sky) {
        skyMat.map = t.sky;
        skyMat.needsUpdate = true;
      }
      for (const lmMat of lightmappedClones.values()) {
        const src = variants[lmMat.userData.canonical]?.flat;
        if (src) {
          if (src.map) lmMat.map = src.map;
          if (src.normalMap) lmMat.normalMap = src.normalMap;
        }
        const lmTex = t[lmMat.userData.lightMapKey];
        if (lmTex) lmMat.lightMap = lmTex;
        lmMat.needsUpdate = true;
      }
    },
  };

  _sharedBank = bank;
  return bank;
}

/**
 * Traverses a GLB root and binds canonical `MAT_*` names onto shared PBR WebP materials.
 */
export function bindSeljukMaterials(
  root,
  bank,
  { castShadow = true, receiveShadow = true, lightMapKey = null, lightMapIntensity = 1.6, keepVertexColors = false } = {},
) {
  root.traverse((obj) => {
    if (!obj.isMesh) return;
    const rawName = (obj.material && obj.material.name) || 'MAT_LIMESTONE';
    const canonical = rawName.split('.')[0];
    const hasColor = Boolean(obj.geometry?.attributes?.color);
    const hasUv1 = Boolean(obj.geometry?.attributes?.uv1);
    const isRoad = canonical === 'MAT_ROAD' || canonical === 'MAT_CARPET';
    const isGlow = canonical === 'MAT_LANTERN_GLASS' || canonical === 'MAT_CLERESTORY';
    obj.material =
      lightMapKey && !isGlow && hasUv1
        ? bank.getLightmappedMaterial(canonical, { lightMapKey, lightMapIntensity, keepVertexColors: hasColor && keepVertexColors })
        : bank.getMaterial(canonical, hasColor);
    obj.castShadow = castShadow && !isRoad && !isGlow;
    obj.receiveShadow = receiveShadow && !isGlow;
  });
  return root;
}
