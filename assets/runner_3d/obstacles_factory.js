import * as THREE from './vendor/three.module.min.js';

export class ObstaclesFactory {
  constructor(sandstoneTex, glowTex, instantiatePredator) {
    this.sandstoneTex = sandstoneTex;
    this.glowTex = glowTex;
    this.instantiatePredator = instantiatePredator;

    this.stoneMat = new THREE.MeshStandardMaterial({
      map: sandstoneTex,
      color: 0xe6d4b8,
      roughness: 0.78,
      metalness: 0.08,
    });
    this.trimMat = new THREE.MeshStandardMaterial({
      color: 0xb9a27e,
      roughness: 0.7,
      metalness: 0.12,
    });
    this.timberMat = new THREE.MeshStandardMaterial({
      color: 0x5c3c22,
      roughness: 0.88,
      metalness: 0.04,
    });
    this.ironMat = new THREE.MeshStandardMaterial({
      color: 0x20252a,
      roughness: 0.45,
      metalness: 0.78,
    });
    this.goldMat = new THREE.MeshStandardMaterial({
      color: 0xf2b94b,
      emissive: 0x6b4300,
      roughness: 0.35,
      metalness: 0.75,
    });
    this.flameOuterMat = new THREE.MeshBasicMaterial({
      color: 0xff5a22,
      transparent: true,
      opacity: 0.88,
    });
    this.flameInnerMat = new THREE.MeshBasicMaterial({
      color: 0xffdf78,
      transparent: true,
      opacity: 0.96,
    });
    this.shadowMat = new THREE.MeshBasicMaterial({
      map: glowTex,
      color: 0x050c0f,
      transparent: true,
      opacity: 0.62,
      depthWrite: false,
    });

    // Shared geometries across all obstacle instances for 60 FPS performance.
    this.shadowGeo = new THREE.PlaneGeometry(1.5, 1.5);
    this.brazierGeo = new THREE.CylinderGeometry(0.18, 0.11, 0.24, 6);
    this.flameGeo = new THREE.ConeGeometry(0.15, 0.44, 6);
    this.plinthGeo = new THREE.BoxGeometry(1.18, 0.34, 1.18);
    this.shaftGeo = new THREE.CylinderGeometry(0.38, 0.46, 2.35, 8);
    this.capGeo = new THREE.BoxGeometry(1.06, 0.28, 1.06);
    this.pyramidCapGeo = new THREE.ConeGeometry(0.68, 0.48, 4);
    this.beamPostGeo = new THREE.BoxGeometry(0.24, 2.45, 0.28);
  }

  _addShadow(g, scale = 1.0) {
    const s = new THREE.Mesh(this.shadowGeo, this.shadowMat);
    s.rotation.x = -Math.PI * 0.5;
    s.position.y = 0.02;
    s.scale.setScalar(scale);
    g.add(s);
  }

  _addBrazierFlame(g, x, y, z, scale = 1.0, phaseOffset = 0) {
    const pot = new THREE.Mesh(this.brazierGeo, this.ironMat);
    pot.position.set(x, y, z);
    pot.scale.setScalar(scale);
    g.add(pot);

    const outer = new THREE.Mesh(this.flameGeo, this.flameOuterMat);
    outer.position.set(x, y + 0.3 * scale, z);
    outer.scale.setScalar(scale * 1.1);
    g.add(outer);

    const inner = new THREE.Mesh(this.flameGeo, this.flameInnerMat);
    inner.position.set(x, y + 0.24 * scale, z);
    inner.scale.setScalar(scale * 0.65);
    g.add(inner);

    const halo = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: this.glowTex,
        color: 0xff8530,
        transparent: true,
        opacity: 0.78,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    halo.position.set(x, y + 0.32 * scale, z);
    halo.scale.set(1.05 * scale, 1.05 * scale, 1);
    g.add(halo);

    return (nowSec) => {
      const pulse = 1.0 + Math.sin(nowSec * 13 + phaseOffset) * 0.16;
      outer.scale.y = scale * 1.15 * pulse;
      inner.scale.y = scale * 0.7 * pulse;
    };
  }

  create(kind) {
    const g = new THREE.Group();

    if (kind === 'lowBarrier') {
      this._addShadow(g, 1.15);
      for (const side of [-1, 1]) {
        const block = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.78, 0.54), this.stoneMat);
        block.position.set(side * 0.68, 0.39, 0);
        g.add(block);
      }
      const beam = new THREE.Mesh(new THREE.BoxGeometry(1.48, 0.36, 0.38), this.timberMat);
      beam.position.y = 0.52;
      g.add(beam);

      for (const bx of [-0.46, 0.46]) {
        const strap = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.4, 0.42), this.ironMat);
        strap.position.set(bx, 0.52, 0);
        g.add(strap);
      }

      const f1 = this._addBrazierFlame(g, -0.68, 0.88, 0, 0.72, 0);
      const f2 = this._addBrazierFlame(g, 0.68, 0.88, 0, 0.72, 1.8);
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
      const plinth = new THREE.Mesh(this.plinthGeo, this.trimMat);
      plinth.position.y = 0.17;
      g.add(plinth);

      const shaft = new THREE.Mesh(this.shaftGeo, this.stoneMat);
      shaft.position.y = 1.5;
      g.add(shaft);

      const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.47, 0.47, 0.18, 8), this.goldMat);
      collar.position.y = 1.98;
      g.add(collar);

      const cap = new THREE.Mesh(this.capGeo, this.trimMat);
      cap.position.y = 2.75;
      g.add(cap);

      const crown = new THREE.Mesh(this.pyramidCapGeo, this.stoneMat);
      crown.rotation.y = Math.PI * 0.25;
      crown.position.y = 3.12;
      g.add(crown);
      return { group: g, mixer: null };
    }

    if (kind === 'dragonFlame') {
      this._addShadow(g, 1.15);
      for (const side of [-1, 1]) {
        const post = new THREE.Mesh(this.beamPostGeo, this.stoneMat);
        post.position.set(side * 0.72, 1.22, 0);
        g.add(post);

        const cap = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.16, 0.34), this.ironMat);
        cap.position.set(side * 0.72, 2.48, 0);
        g.add(cap);
      }

      // High crossbeam at y = 1.72..2.22m so Halil slides cleanly underneath (gap y = 0..1.45m)!
      const lintel = new THREE.Mesh(new THREE.BoxGeometry(1.68, 0.32, 0.34), this.timberMat);
      lintel.position.y = 1.92;
      g.add(lintel);

      const animators = [
        this._addBrazierFlame(g, -0.45, 2.18, 0, 1.1, 0.3),
        this._addBrazierFlame(g, 0.0, 2.22, 0, 1.25, 1.5),
        this._addBrazierFlame(g, 0.45, 2.18, 0, 1.1, 2.7),
      ];
      return {
        group: g,
        mixer: null,
        animate: (t) => {
          for (const fn of animators) fn(t);
        },
      };
    }

    if (kind === 'eagleDive') {
      this._addShadow(g, 0.9);
      const eagle = this.instantiatePredator('eagle');
      if (eagle) {
        eagle.group.rotation.y = Math.PI; // Head-on swoop toward Halil (+Z)
        eagle.group.position.y = 1.65;
        g.add(eagle.group);
        return { group: g, mixer: eagle.mixer };
      }
    }

    if (kind === 'tigerPounce') {
      const tiger = this.instantiatePredator('tiger');
      if (tiger) {
        tiger.group.rotation.y = Math.PI; // Facing Halil across lane
        g.add(tiger.group);
        return { group: g, mixer: tiger.mixer };
      }
    }

    const fb = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.9, 0.5), this.stoneMat);
    fb.position.y = 0.45;
    g.add(fb);
    return { group: g, mixer: null };
  }
}
