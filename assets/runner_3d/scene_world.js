import * as THREE from './vendor/three.module.min.js';
import { bindSeljukMaterials, getSeljukMaterialBank } from './seljuk_textures.js';
import { createMedreseGate } from './medrese_gate_builder.js';
import { createCurvedRoadRibbon, rawCurveX } from './curved_road_ribbon.js';

export { rawCurveX };
export const SEGMENT_LEN = 10;
export const SEGMENT_COUNT = 18;
export const LANE_WIDTH = 1.55;
export const LANE_X = [-LANE_WIDTH, 0, LANE_WIDTH];

function buildInstancedPoolsFromSubtree(root, bank, scene, maxCount) {
  const pools = [];
  if (!root) return pools;
  root.updateMatrixWorld(true);

  root.traverse((obj) => {
    if (!obj.isMesh || !obj.geometry) return;
    const rawName = (obj.material && obj.material.name) || 'MAT_LIMESTONE';
    const canonical = rawName.split('.')[0];
    if (canonical === 'MAT_ROAD') return;
    const geo = obj.geometry.clone();
    geo.applyMatrix4(obj.matrixWorld);
    const mat = bank.getMaterial(canonical, Boolean(geo.attributes.color));

    const inst = new THREE.InstancedMesh(geo, mat, maxCount);
    inst.frustumCulled = false;
    inst.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    const isRoad = canonical === 'MAT_ROAD';
    const isHarran = canonical === 'MAT_HARRAN_DOME' || canonical === 'MAT_CYPRESS';
    const isGlow = canonical === 'MAT_LANTERN_GLASS';
    inst.castShadow = !isRoad && !isHarran && !isGlow;
    inst.receiveShadow = !isGlow;
    scene.add(inst);
    pools.push(inst);
  });
  return pools;
}

export function createWorldEnvironment(scene) {
  const bank = getSeljukMaterialBank();

  scene.background = new THREE.Color(0x284e5c);
  scene.fog = new THREE.FogExp2(0xe2b47c, 0.0058);

  const skyDome = new THREE.Mesh(new THREE.SphereGeometry(190, 24, 16), bank.skyMat);
  scene.add(skyDome);

  // Continuous sunlit Anatolian valley floor grounding Harran domes & cypresses (y = -2.6)
  const valleyFloor = new THREE.Mesh(
    new THREE.PlaneGeometry(300, 300),
    new THREE.MeshStandardMaterial({
      color: 0xc29e70,
      roughness: 0.96,
      metalness: 0.0,
    }),
  );
  valleyFloor.rotation.x = -Math.PI * 0.5;
  valleyFloor.position.set(0, -2.6, -40);
  valleyFloor.receiveShadow = false;
  scene.add(valleyFloor);

  // Golden-hour key sun + sky fill matching concept arena shadows
  const hemiLight = new THREE.HemisphereLight(0xfae2bc, 0x3b4e54, 1.25);
  scene.add(hemiLight);

  const goldenSunKey = new THREE.DirectionalLight(0xffd290, 1.48);
  goldenSunKey.position.set(16, 20, -10);
  goldenSunKey.target.position.set(0, 0, -8);
  goldenSunKey.castShadow = true;
  goldenSunKey.shadow.mapSize.set(1024, 1024);
  goldenSunKey.shadow.camera.left = -12;
  goldenSunKey.shadow.camera.right = 12;
  goldenSunKey.shadow.camera.top = 18;
  goldenSunKey.shadow.camera.bottom = -12;
  goldenSunKey.shadow.camera.near = 2;
  goldenSunKey.shadow.camera.far = 56;
  goldenSunKey.shadow.bias = -0.0005;
  goldenSunKey.shadow.normalBias = 0.025;
  scene.add(goldenSunKey);
  scene.add(goldenSunKey.target);

  const skyFillLight = new THREE.DirectionalLight(0x8bc2da, 0.68);
  skyFillLight.position.set(-16, 18, 12);
  scene.add(skyFillLight);

  const lanternLights = [];
  for (let i = 0; i < 2; i++) {
    const p = new THREE.PointLight(0xffb454, 12, 15, 1.45);
    scene.add(p);
    lanternLights.push(p);
  }

  // Soft radial lantern halos (zero geometric cones)
  const MAX_HALOS = 18;
  const haloPool = [];
  for (let i = 0; i < MAX_HALOS; i++) {
    const sp = new THREE.Sprite(bank.glowSpriteMat);
    sp.visible = false;
    scene.add(sp);
    haloPool.push(sp);
  }

  const gate = createMedreseGate(bank);
  gate.visible = false;
  scene.add(gate);
  const roadRibbon = createCurvedRoadRibbon(bank, scene);

  let viaductPools = [];
  let harranPools = [];

  const attachArchitectureKit = ({ viaductGltf, tackapiGltf } = {}) => {
    for (const p of [...viaductPools, ...harranPools]) {
      scene.remove(p);
      p.geometry.dispose();
    }
    viaductPools = [];
    harranPools = [];

    if (viaductGltf?.scene) {
      const viaductRoot = viaductGltf.scene.getObjectByName('ViaductSeg');
      const harranRoot = viaductGltf.scene.getObjectByName('HarranBackdrop');
      viaductPools = buildInstancedPoolsFromSubtree(viaductRoot, bank, scene, SEGMENT_COUNT);
      harranPools = buildInstancedPoolsFromSubtree(harranRoot, bank, scene, SEGMENT_COUNT);
    }
    if (tackapiGltf) {
      gate.userData.attachGlb?.(tackapiGltf);
    }
  };

  const dummy = new THREE.Object3D();
  const tmpPos = new THREE.Vector3();
  const yAxis = new THREE.Vector3(0, 1, 0);
  const visibleLanternPos = [];

  return {
    segments: [],
    gate,
    lanternLights,
    glowTex: bank.glowTex,
    sandstoneTex: null,
    bank,
    attachArchitectureKit,
    update(totalDist, _nowSec = 0) {
      roadRibbon.update(totalDist);
      const baseAnchor = rawCurveX(totalDist);
      const baseIndex = Math.floor(totalDist / SEGMENT_LEN);
      let haloIdx = 0;
      visibleLanternPos.length = 0;

      for (let i = 0; i < SEGMENT_COUNT; i++) {
        const segIdx = baseIndex - 1 + i;
        const segWorldDist = segIdx * SEGMENT_LEN;
        const localZ = totalDist - segWorldDist;
        const curveX = rawCurveX(segWorldDist) - baseAnchor;
        const prevCurveX = rawCurveX(segWorldDist - SEGMENT_LEN * 0.5) - baseAnchor;
        const nextCurveX = rawCurveX(segWorldDist + SEGMENT_LEN * 0.5) - baseAnchor;
        const yaw = Math.atan2(prevCurveX - nextCurveX, SEGMENT_LEN);

        dummy.position.set(curveX, 0, localZ);
        dummy.rotation.set(0, yaw, 0);
        dummy.scale.set(1, 1, 1);
        dummy.updateMatrix();

        for (const p of viaductPools) p.setMatrixAt(i, dummy.matrix);
        for (const p of harranPools) p.setMatrixAt(i, dummy.matrix);

        // Left arcade brass hanging lantern at (-3.04, 2.44, 0)
        tmpPos.set(-3.04, 2.44, 0).applyAxisAngle(yAxis, yaw).add(dummy.position);
        if (localZ < 6 && localZ > -70 && haloIdx < MAX_HALOS) {
          const sp = haloPool[haloIdx++];
          sp.position.copy(tmpPos);
          sp.scale.set(1.9, 1.9, 1);
          sp.visible = true;
        }
        if (localZ < 6 && localZ > -36) {
          visibleLanternPos.push(tmpPos.clone());
        }
      }

      for (let h = haloIdx; h < MAX_HALOS; h++) haloPool[h].visible = false;
      for (const p of viaductPools) p.instanceMatrix.needsUpdate = true;
      for (const p of harranPools) p.instanceMatrix.needsUpdate = true;

      visibleLanternPos.sort((a, b) => Math.abs(a.z + 6) - Math.abs(b.z + 6));
      for (let i = 0; i < lanternLights.length; i++) {
        if (i < visibleLanternPos.length) {
          lanternLights[i].position.copy(visibleLanternPos[i]);
          lanternLights[i].visible = true;
        } else {
          lanternLights[i].visible = false;
        }
      }
      skyDome.position.set(0, 0, 0);
    },
  };
}
