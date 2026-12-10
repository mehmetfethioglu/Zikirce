import * as THREE from './vendor/three.module.min.js';
import { bindSeljukMaterials, getSeljukMaterialBank } from './seljuk_textures.js';

/**
 * Mounts the sculpted Seljuk Medrese Library Hall GLB (`seljuk_medrese_hall.glb`)
 * around `bookshelfAnchor` at `(0, 0, -1.68)` with warm sunlit directional shadows.
 */
export function createMedreseHallRoom(glowTex, _sandstoneTex) {
  const bank = getSeljukMaterialBank();
  const group = new THREE.Group();

  const bookshelfAnchor = new THREE.Group();
  bookshelfAnchor.position.set(0, 0, -1.68);
  group.add(bookshelfAnchor);

  const sunBeamMat = new THREE.MeshBasicMaterial({
    map: bank.sunbeamTex,
    transparent: true,
    opacity: 0.72,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    side: THREE.DoubleSide,
  });
  const sunBeam = new THREE.Mesh(new THREE.PlaneGeometry(2.0, 3.6), sunBeamMat);
  sunBeam.position.set(-0.25, 4.95, -0.85);
  sunBeam.rotation.set(-0.34, 0.0, -0.22);
  group.add(sunBeam);

  // Balanced against Cycles-baked Medrese lightmap: keeps Halil/books crisp & shadowed
  const hemi = new THREE.HemisphereLight(0xfde8c4, 0x3b2d22, 0.28);
  group.add(hemi);

  const keyLight = new THREE.DirectionalLight(0xffd28c, 0.80);
  keyLight.position.set(3.4, 7.2, 4.6);
  keyLight.target.position.set(-0.4, 0.8, -1.0);
  keyLight.castShadow = true;
  keyLight.shadow.mapSize.set(1024, 1024);
  keyLight.shadow.camera.left = -4.5;
  keyLight.shadow.camera.right = 4.5;
  keyLight.shadow.camera.top = 7.0;
  keyLight.shadow.camera.bottom = -2.0;
  keyLight.shadow.camera.near = 1.0;
  keyLight.shadow.camera.far = 18.0;
  keyLight.shadow.bias = -0.0006;
  keyLight.shadow.normalBias = 0.025;
  group.add(keyLight, keyLight.target);

  const fillLight = new THREE.DirectionalLight(0xcbe2f5, 0.18);
  fillLight.position.set(-3.2, 3.8, 4.8);
  group.add(fillLight);

  const shelfWarmLight = new THREE.PointLight(0xffb658, 1.45, 10.0, 1.35);
  shelfWarmLight.position.set(-1.35, 2.25, 0.65);
  const shelfWarmRight = new THREE.PointLight(0xffb658, 1.45, 10.0, 1.35);
  shelfWarmRight.position.set(1.35, 2.25, 0.65);
  group.add(shelfWarmLight, shelfWarmRight);

  const accentLight = new THREE.PointLight(0x3e8e7e, 0.35, 7.5, 1.4);
  accentLight.position.set(0, 3.8, -0.9);
  group.add(accentLight);

  const lanterns = [];
  for (const lx of [-2.04, 2.04]) {
    const halo = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: glowTex || bank.glowTex,
        color: 0xffc764,
        transparent: true,
        opacity: 0.74,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    halo.position.set(lx, 3.62, -1.16);
    halo.scale.set(1.35, 1.35, 1);
    group.add(halo);
    lanterns.push({ halo, phaseOffset: lx * 1.4 });
  }

  const attachHallGlb = (medreseHallGltf) => {
    if (!medreseHallGltf?.scene) return;
    const prev = group.getObjectByName('MedreseHallGlbRoot');
    if (prev) group.remove(prev);

    const hallRoot = medreseHallGltf.scene.clone(true);
    hallRoot.name = 'MedreseHallGlbRoot';
    bindSeljukMaterials(hallRoot, bank, {
      castShadow: true,
      receiveShadow: true,
      lightMapKey: 'medreseLightmap',
      lightMapIntensity: 1.95,
      keepVertexColors: false,
    });
    group.add(hallRoot);
  };

  const tmpColor = new THREE.Color();
  const setAccentColor = (hex) => {
    try {
      tmpColor.set(hex || '#3E8E7E');
      accentLight.color.copy(tmpColor);
    } catch (_) {}
  };

  return {
    group,
    bookshelfAnchor,
    lanterns,
    shelfWarmLight,
    halilStartPos: new THREE.Vector3(-0.18, 0.01, 2.45),
    halilStandPos: new THREE.Vector3(-0.96, 0.01, 0.55),
    attachHallGlb,
    setAccentColor,
    dispose() {},
  };
}
