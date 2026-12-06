import * as THREE from './vendor/three.module.min.js';
import { GLTFLoader } from './vendor/GLTFLoader.js';
import * as SkeletonUtils from './vendor/SkeletonUtils.js';
import { ObstaclesFactory } from './obstacles_factory.js';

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
    ] = await Promise.all([
      this._loadRaw('./models/halil.glb'),
      this._loadRaw('./models/coin.glb'),
      this._loadRaw('./models/wolf.glb'),
      this._loadRaw('./models/lion.glb'),
      this._loadRaw('./models/tiger.glb'),
      this._loadRaw('./models/eagle.glb'),
      this._loadRaw('./models/dragon.glb'),
    ]);

    const halilGroup = normalizeModel(halilGltf.scene, 2.2, 'y', Math.PI);
    halilGroup.traverse((o) => {
      if (o.isMesh && o.material) {
        if (o.material.map) {
          o.material.map.anisotropy = 4;
        }
        o.material.roughnessMap = null;
        o.material.metalnessMap = null;
        o.material.roughness = 0.88;
        o.material.metalness = 0.02;
        o.material.needsUpdate = true;
      }
    });
    halilGroup.add(createContactShadow(this.glowTex, 0.72));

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
    this.halilData = { group: halilGroup, mixer: halilMixer, clips };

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
    this._registerPredator('wolf', wolfGltf, 1.08, 'y', Math.PI, ['Gallop', 'Attack']);
    this._registerPredator('lion', lionGltf, 1.18, 'y', Math.PI, ['Gallop']);
    this._registerPredator('tiger', tigerGltf, 1.12, 'y', Math.PI, ['Gallop']);
    this._registerPredator('eagle', eagleGltf, 1.45, 'x', Math.PI, ['eagle_flyA']);
    this._registerPredator('dragon', dragonGltf, 1.62, 'x', Math.PI, ['DragonArmature|Dragon_Flying', 'DragonArmature|Dragon_Attack']);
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
    if (entry.animations.length > 0) {
      mixer = new THREE.AnimationMixer(clonedRoot);
      let chosen = null;
      for (const pref of entry.preferredClips) {
        chosen = entry.animations.find((a) => a.name === pref) || chosen;
        if (chosen) break;
      }
      chosen = chosen || entry.animations[0];
      if (chosen) {
        mixer.clipAction(chosen).play();
      }
    }
    return { group: wrapped, mixer, kind };
  }

  spawnCoinMesh() {
    return this.coinProto ? this.coinProto.clone() : new THREE.Group();
  }

  createObstacleMesh(kind) {
    return this.obstaclesFactory.create(kind);
  }
}
