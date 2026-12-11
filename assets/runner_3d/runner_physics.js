import * as THREE from './vendor/three.module.min.js';
import { LANE_X } from './scene_world.js';
import { rawCurveX } from './curved_road_ribbon.js';

export function createRunnerPhysics({ scene, itemsGroup, bank, world }) {
  let coins = [];
  let obstacles = [];
  const sparks = [];
  let nextSpawnDist = 18;
  let rngSeed = 2026;

  function rand() {
    rngSeed = (rngSeed * 1664525 + 1013904223) >>> 0;
    return rngSeed / 4294967296;
  }

  function clearSparks() {
    for (let i = sparks.length - 1; i >= 0; i--) {
      scene.remove(sparks[i].sprite);
      sparks[i].sprite.material.dispose();
    }
    sparks.length = 0;
  }

  function emitSparks(pos, colorHex, count = 6) {
    for (let i = 0; i < count; i++) {
      const mat = new THREE.SpriteMaterial({
        map: world.glowTex,
        color: colorHex,
        transparent: true,
        opacity: 0.92,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const sp = new THREE.Sprite(mat);
      sp.position.copy(pos);
      sp.scale.set(0.42, 0.42, 1);
      scene.add(sp);
      sparks.push({
        sprite: sp,
        vel: new THREE.Vector3(
          (Math.random() - 0.5) * 3.0,
          1.4 + Math.random() * 2.2,
          (Math.random() - 0.5) * 2.4,
        ),
        life: 0.48,
      });
    }
  }

  function stepSparks(dt) {
    for (let i = sparks.length - 1; i >= 0; i--) {
      const sp = sparks[i];
      sp.life -= dt;
      sp.sprite.position.addScaledVector(sp.vel, dt);
      sp.vel.y -= 5.8 * dt;
      sp.sprite.material.opacity = Math.max(0, sp.life * 2.0);
      if (sp.life <= 0) {
        scene.remove(sp.sprite);
        sp.sprite.material.dispose();
        sparks.splice(i, 1);
      }
    }
  }

  function reset(seed = 2026) {
    for (const c of coins) itemsGroup.remove(c.mesh);
    for (const o of obstacles) itemsGroup.remove(o.mesh);
    coins = [];
    obstacles = [];
    clearSparks();
    nextSpawnDist = 14;
    rngSeed = seed >>> 0;
  }

  function spawnIdleShowcaseCoins() {
    for (let i = 0; i < 8; i++) {
      const mesh = bank.spawnCoinMesh();
      itemsGroup.add(mesh);
      coins.push({
        worldDist: 9 + i * 3.4,
        lane: i < 4 ? 1 : (i % 3),
        mesh,
        collected: false,
      });
    }
  }

  function spawnTrackChunk(worldDist, activePredatorKind) {
    const safeLane = Math.floor(rand() * 3);
    const blockedLanes = [0, 1, 2].filter((l) => l !== safeLane);
    const obsLane = blockedLanes[Math.floor(rand() * blockedLanes.length)];

    let obsKind = 'lowBarrier';
    const r = rand();
    if (activePredatorKind === 'eagle' && r < 0.45) obsKind = 'eagleDive';
    else if (activePredatorKind === 'tiger' && r < 0.45) obsKind = 'tigerPounce';
    else if (activePredatorKind === 'dragon' && r < 0.48) obsKind = 'dragonFlame';
    else if (r < 0.54) obsKind = 'lowBarrier';
    else obsKind = 'tallPillar';

    const built = bank.createObstacleMesh(obsKind);
    itemsGroup.add(built.group);
    obstacles.push({
      worldDist,
      lane: obsLane,
      targetLane: obsKind === 'tigerPounce' ? safeLane : obsLane,
      pounced: false,
      kind: obsKind,
      mesh: built.group,
      mixer: built.mixer,
      animate: built.animate,
      resolved: false,
    });

    const coinCount = 3 + Math.floor(rand() * 3);
    for (let i = 0; i < coinCount; i++) {
      const cMesh = bank.spawnCoinMesh();
      itemsGroup.add(cMesh);
      coins.push({
        worldDist: worldDist + i * 2.5 - 2.0,
        lane: safeLane,
        mesh: cMesh,
        collected: false,
      });
    }
  }

  function stepActiveRun(dt, nowSec, s, callbacks) {
    const targetX = LANE_X[s.lane];
    s.laneVisualX += (targetX - s.laneVisualX) * (1 - Math.exp(-15 * dt));

    if (s.isJumping) {
      s.jumpElapsed += dt;
      const p = s.jumpElapsed / 0.56;
      if (p >= 1) {
        s.isJumping = false;
        s.jumpHeight = 0;
        if (s.slideRemaining <= 0) callbacks.onLandRun();
      } else {
        s.jumpHeight = Math.sin(p * Math.PI) * 1.38;
      }
    }
    if (s.slideRemaining > 0) {
      s.slideRemaining = Math.max(0, s.slideRemaining - dt);
      if (s.slideRemaining === 0 && !s.isJumping) callbacks.onLandRun();
    }

    s.stumbleFlash = Math.max(0, s.stumbleFlash - dt);
    s.shake = Math.max(0, s.shake - dt * 2.8);
    s.predatorProximity = Math.max(0.18, s.predatorProximity - dt * 0.035);

    while (
      nextSpawnDist < s.distanceMeters + 115 &&
      (s.sanctuaryWorldDist === null || nextSpawnDist < s.sanctuaryWorldDist - 24)
    ) {
      spawnTrackChunk(nextSpawnDist, s.activePredatorKind);
      nextSpawnDist += 17.5 + rand() * 7.5;
    }

    for (let i = obstacles.length - 1; i >= 0; i--) {
      const ob = obstacles[i];
      if (ob.mixer) ob.mixer.update(dt * (ob.kind === 'tigerPounce' ? 1.7 : 1.45));
      if (ob.animate) ob.animate(nowSec);
      const dz = s.distanceMeters - ob.worldDist;
      if (ob.kind === 'tigerPounce' && !ob.pounced && dz > -22) ob.pounced = true;
      if (ob.pounced) ob.lane += (ob.targetLane - ob.lane) * Math.min(1, dt * 6.0);

      if (!ob.resolved && dz >= -0.95 && dz <= 0.95) {
        const obX = LANE_X[Math.round(ob.lane)] ?? 0;
        if (Math.abs(s.laneVisualX - obX) < 0.78) {
          const clearedByJump = ob.kind === 'lowBarrier' && s.jumpHeight > 0.62;
          const clearedBySlide =
            (ob.kind === 'eagleDive' || ob.kind === 'dragonFlame') && s.slideRemaining > 0.05;
          if (!clearedByJump && !clearedBySlide) {
            ob.resolved = true;
            s.stumbleFlash = 0.65;
            s.shake = 0.65;
            s.predatorProximity += 0.42;
            if (s.predatorProximity >= 0.98) {
              callbacks.onCaught();
              return 'caught';
            }
            callbacks.onStumble();
          }
        }
      }
      if (dz > 1.8) {
        itemsGroup.remove(ob.mesh);
        obstacles.splice(i, 1);
      }
    }

    for (let i = coins.length - 1; i >= 0; i--) {
      const c = coins[i];
      const dz = s.distanceMeters - c.worldDist;
      if (!c.collected && dz >= -1.2 && dz <= 1.2) {
        const cx = LANE_X[c.lane];
        if (Math.abs(s.laneVisualX - cx) < 1.35 && s.jumpHeight < 1.85) {
          c.collected = true;
          s.coinsCollected += 1;
          emitSparks(c.mesh.position.clone().add(new THREE.Vector3(0, 0.5, 0)), 0xffe073, 6);
          itemsGroup.remove(c.mesh);
          coins.splice(i, 1);
          callbacks.onCoin();
          continue;
        }
      }
      if (dz > 1.8) {
        itemsGroup.remove(c.mesh);
        coins.splice(i, 1);
      }
    }
    return null;
  }

  function positionItems(baseDist, anchorCurve, nowSec) {
    for (const c of coins) {
      const dz = baseDist - c.worldDist;
      const cx = rawCurveX(c.worldDist) - anchorCurve + LANE_X[c.lane];
      c.mesh.position.set(cx, 0.72 + Math.sin(nowSec * 4.2 + c.worldDist) * 0.14, dz);
      c.mesh.rotation.y = nowSec * 3.1 + c.worldDist * 0.4;
    }
    for (const ob of obstacles) {
      const dz = baseDist - ob.worldDist;
      const laneIdxFloat = Math.max(0, Math.min(2, ob.lane));
      const ox = rawCurveX(ob.worldDist) - anchorCurve + (laneIdxFloat - 1) * LANE_X[2];
      ob.mesh.position.set(ox, 0, dz);
    }
  }

  return {
    reset,
    spawnIdleShowcaseCoins,
    spawnTrackChunk,
    emitSparks,
    stepSparks,
    stepActiveRun,
    positionItems,
    setNextSpawnDist: (d) => {
      nextSpawnDist = d;
    },
    setSeed: (seed) => {
      rngSeed = seed >>> 0;
    },
    dispose: clearSparks,
  };
}
