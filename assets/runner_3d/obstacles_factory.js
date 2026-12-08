import * as THREE from './vendor/three.module.min.js';
import { bindSeljukMaterials, getSeljukMaterialBank } from './seljuk_textures.js';

export class ObstaclesFactory {
  constructor(sandstoneTex, glowTex, instantiatePredator) {
    this.bank = getSeljukMaterialBank();
    this.sandstoneTex = sandstoneTex;
    this.glowTex = glowTex || this.bank.glowTex;
    this.instantiatePredator = instantiatePredator;

    this.flameOuterMat = new THREE.MeshBasicMaterial({
      color: 0xff6228,
      transparent: true,
      opacity: 0.88,
    });
    this.flameInnerMat = new THREE.MeshBasicMaterial({
      color: 0xffe482,
      transparent: true,
      opacity: 0.96,
    });
    this.shadowMat = new THREE.MeshBasicMaterial({
      map: this.glowTex,
      color: 0x0b161b,
      transparent: true,
      opacity: 0.44,
      depthWrite: false,
    });

    this.shadowGeo = new THREE.PlaneGeometry(1.6, 1.5);
    this.flameGeo = new THREE.ConeGeometry(0.12, 0.30, 6);
    this._kitNodes = new Map();
  }

  setKit(obstaclesGltf) {
    this._kitNodes.clear();
    if (!obstaclesGltf?.scene) return;
    bindSeljukMaterials(obstaclesGltf.scene, this.bank, {
      castShadow: true,
      receiveShadow: true,
    });
    for (const key of ['ObstacleLowBarrier', 'ObstacleTallPillar', 'ObstacleBazaarAwning']) {
      const node = obstaclesGltf.scene.getObjectByName(key);
      if (node) this._kitNodes.set(key, node);
    }
  }

  _addShadow(g, scale = 1.0) {
    const s = new THREE.Mesh(this.shadowGeo, this.shadowMat);
    s.rotation.x = -Math.PI * 0.5;
    s.position.y = 0.02;
    s.scale.setScalar(scale);
    g.add(s);
  }

  _addEmberFlame(g, x, y, z, phaseOffset = 0) {
    const outer = new THREE.Mesh(this.flameGeo, this.flameOuterMat);
    outer.position.set(x, y + 0.14, z);
    g.add(outer);

    const inner = new THREE.Mesh(this.flameGeo, this.flameInnerMat);
    inner.position.set(x, y + 0.10, z);
    inner.scale.setScalar(0.58);
    g.add(inner);

    const halo = new THREE.Sprite(this.bank.glowSpriteMat);
    halo.position.set(x, y + 0.16, z);
    halo.scale.set(0.85, 0.85, 1);
    g.add(halo);

    return (nowSec) => {
      const pulse = 1.0 + Math.sin(nowSec * 12 + phaseOffset) * 0.14;
      outer.scale.y = pulse;
      inner.scale.y = 0.58 * pulse;
    };
  }

  create(kind) {
    const g = new THREE.Group();

    if (kind === 'lowBarrier') {
      this._addShadow(g, 1.25);
      const proto = this._kitNodes.get('ObstacleLowBarrier');
      if (proto) g.add(proto.clone(true));
      const f1 = this._addEmberFlame(g, -0.76, 0.44, 0.08, 0);
      const f2 = this._addEmberFlame(g, 0.76, 0.44, 0.08, 1.9);
      return {
        group: g,
        mixer: null,
        animate: (t) => {
          f1(t);
          f2(t);
        },
      };
    }

    if (kind === 'tallPillar') {
      this._addShadow(g, 1.0);
      const proto = this._kitNodes.get('ObstacleTallPillar');
      if (proto) g.add(proto.clone(true));
      return { group: g, mixer: null };
    }

    if (kind === 'dragonFlame') {
      this._addShadow(g, 1.15);
      const proto = this._kitNodes.get('ObstacleBazaarAwning');
      if (proto) g.add(proto.clone(true));
      const halos = [];
      for (const lx of [-0.32, 0.32]) {
        const sp = new THREE.Sprite(this.bank.glowSpriteMat);
        sp.position.set(lx, 1.73, 0.04);
        sp.scale.set(0.88, 0.88, 1);
        g.add(sp);
        halos.push({ sp, offset: lx * 3.0 });
      }
      return {
        group: g,
        mixer: null,
        animate: (t) => {
          for (const h of halos) {
            const s = 0.86 + Math.sin(t * 5.0 + h.offset) * 0.08;
            h.sp.scale.set(s, s, 1);
          }
        },
      };
    }

    if (kind === 'eagleDive') {
      this._addShadow(g, 0.9);
      const eagle = this.instantiatePredator('eagle');
      if (eagle) {
        eagle.group.rotation.y = Math.PI;
        eagle.group.position.y = 1.65;
        g.add(eagle.group);
        return { group: g, mixer: eagle.mixer };
      }
    }

    if (kind === 'tigerPounce') {
      const tiger = this.instantiatePredator('tiger');
      if (tiger) {
        tiger.group.rotation.y = Math.PI;
        g.add(tiger.group);
        return { group: g, mixer: tiger.mixer };
      }
    }

    const fb = new THREE.Mesh(
      new THREE.BoxGeometry(1.1, 0.9, 0.5),
      this.bank.getMaterial('MAT_LIMESTONE', false),
    );
    fb.position.y = 0.45;
    g.add(fb);
    return { group: g, mixer: null };
  }
}
