import * as THREE from './vendor/three.module.min.js';
import { GLTFLoader } from './vendor/GLTFLoader.js';
import * as SkeletonUtils from './vendor/SkeletonUtils.js';
import { ObstaclesFactory } from './obstacles_factory.js';
import { preloadSeljukTextures } from './seljuk_textures.js';

function normalizeModel(root, targetSize, fitAxis = 'y', yawRad = Math.PI) {
  const wrapper = new THREE.Group();
  const holder = new THREE.Group();
  holder.add(root);
  holder.rotation.y = yawRad;

  holder.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(holder);
  const size = new THREE.Vector3();
  box.getSize(size);

  const span = fitAxis === 'x' ? size.x : fitAxis === 'z' ? size.z : size.y;
  const scale = span > 0.0001 ? targetSize / span : 1.0;

  holder.scale.setScalar(scale);
  holder.updateMatrixWorld(true);

  const scaledBox = new THREE.Box3().setFromObject(holder);
  const scaledCenter = new THREE.Vector3();
  scaledBox.getCenter(scaledCenter);

  holder.position.x -= scaledCenter.x;
  holder.position.z -= scaledCenter.z;
  holder.position.y -= scaledBox.min.y;

  wrapper.add(holder);
  return wrapper;
}

function createContactShadow(glowTex, radius = 0.85) {
  const mat = new THREE.MeshBasicMaterial({
    map: glowTex,
    color: 0x050c0f,
    transparent: true,
    opacity: 0.65,
    depthWrite: false,
  });
  const disc = new THREE.Mesh(new THREE.PlaneGeometry(radius * 2, radius * 2), mat);
  disc.rotation.x = -Math.PI * 0.5;
  disc.position.y = 0.02;
  return disc;
}

export class RunnerAssetBank {
  constructor(glowTex, sandstoneTex) {
    this.loader = new GLTFLoader();
    this.glowTex = glowTex;
    this.halilData = null;
    this.coinProto = null;
    this.archKits = {};
    this.predators = new Map();
    this.obstaclesFactory = new ObstaclesFactory(
      sandstoneTex,
      glowTex,
      (kind) => this.instantiatePredator(kind),
    );
  }

  async _loadRaw(url) {
    return new Promise((resolve, reject) => {
      this.loader.load(url, resolve, undefined, reject);
    });
  }

  async loadCore() {
    const [
      halilGltf,
      coinGltf,
      wolfGltf,
      lionGltf,
      tigerGltf,
      eagleGltf,
      dragonGltf,
      viaductGltf,
      obstaclesGltf,
      tackapiGltf,
      medreseHallGltf,
    ] = await Promise.all([
      this._loadRaw('./models/halil.glb'),
      this._loadRaw('./models/coin.glb'),
      this._loadRaw('./models/wolf.glb'),
      this._loadRaw('./models/lion.glb'),
      this._loadRaw('./models/tiger.glb'),
      this._loadRaw('./models/eagle.glb'),
      this._loadRaw('./models/dragon.glb'),
      this._loadRaw('./models/seljuk_viaduct_kit.glb'),
      this._loadRaw('./models/seljuk_obstacles_kit.glb'),
      this._loadRaw('./models/seljuk_tackapi_gate.glb'),
      this._loadRaw('./models/seljuk_medrese_hall.glb'),
      preloadSeljukTextures(),
    ]);
    this.archKits = { viaductGltf, obstaclesGltf, tackapiGltf, medreseHallGltf };
    this.obstaclesFactory.setKit(obstaclesGltf);

    const tuneHalilMat = (mat) => {
      if (!mat) return;
      const mName = (mat.name || '').toLowerCase();
      mat.roughnessMap = null;
      mat.metalnessMap = null;
      if (mat.map) {
        mat.map.anisotropy = 4;
        mat.emissiveMap = mat.map;
        mat.emissive = new THREE.Color(0xffffff);
        mat.emissiveIntensity = mName.includes('eye') ? 0.22 : (mName.includes('skin') ? 0.14 : 0.20);
      } else {
        mat.emissiveMap = null;
        mat.emissive = mat.color ? mat.color.clone() : new THREE.Color(0x000000);
        mat.emissiveIntensity = mName.includes('hand') ? 0.10 : 0.14;
      }
      if (mName.includes('eye')) {
        mat.roughness = 0.04;
        mat.metalness = 0.0;
        if ('specularIntensity' in mat) mat.specularIntensity = 0.92;
      } else if (mName.includes('gold')) {
        mat.roughness = 0.42;
        mat.metalness = 0.12;
        if ('specularIntensity' in mat) mat.specularIntensity = 0.42;
      } else if (mName.includes('skin')) {
        mat.roughness = 0.76;
        mat.metalness = 0.0;
        if ('specularIntensity' in mat) mat.specularIntensity = 0.22;
      } else {
        mat.roughness = 0.82;
        mat.metalness = 0.0;
        if ('specularIntensity' in mat) mat.specularIntensity = 0.16;
      }
      mat.needsUpdate = true;
    };

    halilGltf.scene.traverse((o) => {
      if (o.isMesh && o.material) {
        o.castShadow = true;
        if (Array.isArray(o.material)) {
          o.material.forEach(tuneHalilMat);
        } else {
          tuneHalilMat(o.material);
        }
      }
    });

    let headBone = null;
    halilGltf.scene.traverse((o) => {
      if (!headBone && (o.isBone || o.type === 'Bone') && /head$/i.test(o.name)) {
        headBone = o;
      }
    });

    const halilGroup = normalizeModel(halilGltf.scene, 1.74, 'y', Math.PI);
    halilGroup.add(createContactShadow(this.glowTex, 0.58));

    const portraitLight = new THREE.PointLight(0xfff4e6, 1.35, 6.5, 1.25);
    portraitLight.position.set(0.0, 1.42, -1.55);
    halilGroup.add(portraitLight);

    const halilMixer = new THREE.AnimationMixer(halilGltf.scene);
    const clips = {};
    for (const clip of halilGltf.animations || []) {
      const act = halilMixer.clipAction(clip);
      if (clip.name === 'Jump' || clip.name === 'Slide') {
        act.setLoop(THREE.LoopOnce);
        act.clampWhenFinished = true;
      }
      clips[clip.name] = act;
    }
    this.halilData = {
      group: halilGroup,
      mixer: halilMixer,
      clips,
      portraitLight,
      headBone,
    };

    const coinGroup = normalizeModel(coinGltf.scene, 0.78, 'y', 0);
    coinGroup.traverse((o) => {
      if (o.isMesh) {
        o.material = new THREE.MeshStandardMaterial({
          color: 0xffcf46,
          emissive: 0x7c4800,
          emissiveIntensity: 0.85,
          metalness: 0.9,
          roughness: 0.16,
        });
      }
    });
    const coinHalo = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: this.glowTex,
        color: 0xffd25a,
        transparent: true,
        opacity: 0.5,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    coinHalo.position.set(0, 0.39, 0);
    coinHalo.scale.set(1.25, 1.25, 1);
    coinGroup.add(coinHalo);
    this.coinProto = coinGroup;

    // Yaw verified so all 5 chasers face forward (-Z) chasing Halil's back.
    this._registerPredator('wolf', wolfGltf, 0.94, 'y', Math.PI, ['Gallop', 'Attack']);
    this._registerPredator('lion', lionGltf, 1.02, 'y', Math.PI, ['Gallop']);
    this._registerPredator('tiger', tigerGltf, 0.98, 'y', Math.PI, ['Gallop']);
    this._registerPredator('eagle', eagleGltf, 1.32, 'x', Math.PI, ['eagle_flyA']);
    this._registerPredator('dragon', dragonGltf, 1.48, 'x', Math.PI, ['DragonArmature|Dragon_Flying', 'DragonArmature|Dragon_Attack']);
  }

  async loadSecondaryPredators() {}

  _registerPredator(kind, gltf, size, axis, yaw, preferredClips) {
    this.predators.set(kind, {
      scene: gltf.scene,
      animations: gltf.animations || [],
      size,
      axis,
      yaw,
      preferredClips,
    });
  }

  instantiatePredator(kind) {
    const entry = this.predators.get(kind) || this.predators.get('wolf');
    if (!entry) return null;
    const clonedRoot = SkeletonUtils.clone(entry.scene);
    const wrapped = normalizeModel(clonedRoot, entry.size, entry.axis, entry.yaw);
    wrapped.traverse((o) => {
      if (o.isMesh && o.material) {
        o.material = o.material.clone();
        o.material.roughnessMap = null;
        o.material.metalnessMap = null;
        if (kind === 'dragon') {
          o.material.emissive = new THREE.Color(0x3a0f00);
          o.material.emissiveIntensity = 0.42;
          o.material.roughness = 0.62;
          o.material.metalness = 0.14;
        } else {
          o.material.roughness = 0.8;
          o.material.metalness = 0.04;
        }
        o.material.needsUpdate = true;
      }
    });
    wrapped.add(createContactShadow(this.glowTex, kind === 'dragon' || kind === 'eagle' ? 0.72 : 0.9));

    let mixer = null;
    let action = null;
    let clipDuration = 0.8;
    if (entry.animations.length > 0) {
      mixer = new THREE.AnimationMixer(clonedRoot);
      let chosen = null;
      for (const pref of entry.preferredClips) {
        chosen = entry.animations.find((a) => a.name === pref) || chosen;
        if (chosen) break;
      }
      chosen = chosen || entry.animations[0];
      if (chosen) {
        action = mixer.clipAction(chosen);
        action.play();
        clipDuration = chosen.duration || 0.8;
      }
    }
    return { group: wrapped, mixer, action, clipDuration, kind };
  }

  spawnCoinMesh() {
    return this.coinProto ? this.coinProto.clone() : new THREE.Group();
  }

  createObstacleMesh(kind) {
    return this.obstaclesFactory.create(kind);
  }
}
