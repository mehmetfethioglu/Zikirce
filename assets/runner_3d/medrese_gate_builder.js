import * as THREE from './vendor/three.module.min.js';
import { bindSeljukMaterials } from './seljuk_textures.js';

/**
 * Creates the sanctuary Taçkapı gate container and populates it from
 * `seljuk_tackapi_gate.glb` once loaded, adding interior vestibule lighting
 * and soft radial lantern halos (zero geometric light cones).
 */
export function createMedreseGate(bank) {
  const g = new THREE.Group();

  const warmGlowMat = new THREE.MeshBasicMaterial({
    color: 0xffd57c,
    transparent: true,
    opacity: 0.78,
    fog: false,
  });
  const interiorLightWall = new THREE.Mesh(new THREE.PlaneGeometry(4.3, 5.4), warmGlowMat);
  interiorLightWall.position.set(0, 2.85, -3.88);
  g.add(interiorLightWall);

  const gateLight = new THREE.PointLight(0xffcb68, 14, 24, 1.3);
  gateLight.position.set(0, 3.2, -1.35);
  g.add(gateLight);

  for (const side of [-1, 1]) {
    const halo = new THREE.Sprite(bank.glowSpriteMat);
    halo.position.set(side * 2.88, 4.25, 1.30);
    halo.scale.set(2.4, 2.4, 1);
    g.add(halo);
  }

  g.userData.attachGlb = (tackapiGltf) => {
    if (!tackapiGltf?.scene) return;
    const prev = g.getObjectByName('TackapiGlbRoot');
    if (prev) g.remove(prev);

    const modelRoot = tackapiGltf.scene.clone(true);
    modelRoot.name = 'TackapiGlbRoot';
    bindSeljukMaterials(modelRoot, bank, {
      castShadow: true,
      receiveShadow: true,
      lightMapKey: 'tackapiLightmap',
      lightMapIntensity: 1.35,
      keepVertexColors: true,
    });
    g.add(modelRoot);
  };

  return g;
}
