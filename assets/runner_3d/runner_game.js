import * as THREE from './vendor/three.module.min.js';
import { createWorldEnvironment, LANE_X, rawCurveX } from './scene_world.js';
import { RunnerAssetBank } from './model_loader.js';
import { attachLibraryToRunner } from './medrese_bookshelf_controller.js';

const SANCTUARY_WARN_SECONDS = 9.0;
const PREDATOR_THRESHOLDS = [
  ['wolf', 0],
  ['lion', 180],
  ['tiger', 360],
  ['eagle', 540],
  ['dragon', 720],
];

class CuhelaRunner3D {
  constructor(canvas) {
    this.canvas = canvas;
    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(56, 1, 0.25, 220);
    this.renderer = new THREE.WebGLRenderer({
      canvas,
      antialias: true,
      powerPreference: 'high-performance',
    });
    const isApple = /iPhone|iPad|iPod/i.test(navigator.userAgent || '');
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, isApple ? 1.5 : 2.0));
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.15;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;

    this._lifecyclePaused = Boolean(document.hidden);
    const setLifecyclePaused = (paused) => {
      this._lifecyclePaused = Boolean(paused);
      if (!this._lifecyclePaused) this.lastFrameMs = performance.now();
    };
    canvas.addEventListener('webglcontextlost', (e) => {
      e.preventDefault();
      this._lifecyclePaused = true;
      this._postBridge({ type: 'contextLost' });
    });
    canvas.addEventListener('webglcontextrestored', () => {
      setLifecyclePaused(document.hidden);
    });
    document.addEventListener('visibilitychange', () => setLifecyclePaused(document.hidden));
    window.addEventListener('pagehide', () => setLifecyclePaused(true));
    window.addEventListener('pageshow', () => setLifecyclePaused(document.hidden));

    this.world = createWorldEnvironment(this.scene);
    this.bank = new RunnerAssetBank(this.world.glowTex, this.world.sandstoneTex);

    this.state = {
      phase: 'idleAtGate',
      lane: 1,
      laneVisualX: 0,
      jumpElapsed: 0,
      isJumping: false,
      jumpHeight: 0,
      slideRemaining: 0,
      stumbleFlash: 0,
      shake: 0,
      distanceMeters: 0,
      startingTotalMeters: 0,
      remainingRunSeconds: 30,
      maxRunSeconds: 30,
      coinsCollected: 0,
      predatorProximity: 0.24,
      activePredatorKind: 'wolf',
      previewPredatorOverride: null,
      paused: false,
      sanctuaryWorldDist: null,
    };

    this.activeClipName = '';
    this.chaser = null;
    this.chaserKind = null;
    this.chaserGroup = new THREE.Group();
    this.scene.add(this.chaserGroup);

    this.itemsGroup = new THREE.Group();
    this.scene.add(this.itemsGroup);

    this.coins = [];
    this.obstacles = [];
    this.sparks = [];
    this.nextSpawnDist = 18;
    this.rngSeed = 2026;
    this.lastFrameMs = 0;
    this.lastHudPostMs = 0;
    this.lastEmberMs = 0;
    this.readyPosted = false;
    this.activeMode = 'runner';
    this.libraryStage = null;
    this.halilYaw = Math.PI;

    this._bindResize();
    this._bindInput();
  }

  async init() {
    this._handleResize();
    await this.bank.loadCore();
    this.world.attachArchitectureKit(this.bank.archKits);
    this.libraryStage?.room?.attachHallGlb?.(this.bank.archKits.medreseHallGltf);
    if (this.bank.halilData) {
      this.scene.add(this.bank.halilData.group);
      this._playHalilClip('Idle');
    }
    this._ensureChaser('wolf');
    this.resetToIdle(30, 0);

    const params = new URLSearchParams(window.location.search);
    const previewPred = params.get('predator');
    if (previewPred) {
      await this.bank.loadSecondaryPredators();
      this.setPreviewPredator(previewPred);
    }
    if (params.get('autorun') === '1') {
      const sec = Number(params.get('sec') || '25');
      const dist = Number(params.get('dist') || '0');
      this.startRun(sec, dist);
    } else if (params.get('mode') === 'library') {
      this.libraryStage?.enterDemo();
    }

    this._postBridge({ type: 'ready' });
    this.readyPosted = true;
    this.lastFrameMs = performance.now();
    requestAnimationFrame((t) => this._loop(t));
  }

  _rand() {
    this.rngSeed = (this.rngSeed * 1664525 + 1013904223) >>> 0;
    return this.rngSeed / 4294967296;
  }

  _playHalilClip(name) {
    if (!this.bank.halilData || this.activeClipName === name) return;
    const { clips } = this.bank.halilData;
    const nextAction = clips[name] || clips.Run || clips.Idle;
    const prevAction = clips[this.activeClipName];
    if (!nextAction) return;
    nextAction.reset();
    if (name === 'Jump' || name === 'Slide') {
      nextAction.setEffectiveTimeScale(1.15);
    } else {
      nextAction.setEffectiveTimeScale(1.0);
    }
    nextAction.play();
    if (prevAction && prevAction !== nextAction) {
      prevAction.crossFadeTo(nextAction, 0.14, true);
    }
    this.activeClipName = name;
  }

  _ensureChaser(kind) {
    if (this.chaserKind === kind && this.chaser) return;
    const targetEntryReady = this.bank.predators.has(kind);
    const desired = targetEntryReady ? kind : 'wolf';
    if (this.chaser && this.chaserKind === desired) return;

    while (this.chaserGroup.children.length > 0) {
      this.chaserGroup.remove(this.chaserGroup.children[0]);
    }
    const inst = this.bank.instantiatePredator(desired);
    if (inst) {
      this.chaser = inst;
      this.chaserKind = desired;
      this.chaserGroup.add(inst.group);
    }
  }

  _predatorForMeters(totalMeters) {
    if (this.state.previewPredatorOverride) {
      return this.state.previewPredatorOverride;
    }
    const cyc = ((totalMeters % 900) + 900) % 900;
    let selected = 'wolf';
    for (const [kind, threshold] of PREDATOR_THRESHOLDS) {
      if (cyc >= threshold) selected = kind;
    }
    return selected;
  }

  _clearDynamicItems() {
    for (const c of this.coins) this.itemsGroup.remove(c.mesh);
    for (const o of this.obstacles) this.itemsGroup.remove(o.mesh);
    this.coins = [];
    this.obstacles = [];
  }

  resetToIdle(runSeconds = 30, startingTotalMeters = 0) {
    this._clearDynamicItems();
    const s = this.state;
    s.phase = 'idleAtGate';
    s.lane = 1;
    s.laneVisualX = 0;
    s.jumpElapsed = 0;
    s.isJumping = false;
    s.jumpHeight = 0;
    s.slideRemaining = 0;
    s.stumbleFlash = 0;
    s.shake = 0;
    s.distanceMeters = 0;
    s.startingTotalMeters = startingTotalMeters;
    s.remainingRunSeconds = Math.max(5, runSeconds);
    s.maxRunSeconds = s.remainingRunSeconds;
    s.coinsCollected = 0;
    s.predatorProximity = 0.24;
    s.activePredatorKind = this._predatorForMeters(startingTotalMeters);
    s.sanctuaryWorldDist = null;
    this.world.gate.visible = true;
    this.nextSpawnDist = 14;
    this._spawnIdleShowcaseCoins();
    this._playHalilClip('Idle');
    this._ensureChaser(s.activePredatorKind);
    this._postHud(true);
  }

  startRun(runSeconds = 30, startingTotalMeters = 0) {
    this.resetToIdle(runSeconds, startingTotalMeters);
    const s = this.state;
    s.phase = 'running';
    this.rngSeed = (Date.now() ^ (startingTotalMeters + 97)) >>> 0;
    this.nextSpawnDist = 20;
    this._spawnTrackChunk(20);
    this._playHalilClip('Run');
    this._postHud(true);
  }

  setPaused(paused) {
    this.state.paused = Boolean(paused);
    if (!this.state.paused && !this._lifecyclePaused) {
      this.lastFrameMs = performance.now();
    }
  }

  setPreviewPredator(kind) {
    this.state.previewPredatorOverride = kind || null;
    if (kind) {
      this.state.activePredatorKind = kind;
      this._ensureChaser(kind);
    }
  }

  _spawnIdleShowcaseCoins() {
    for (let i = 0; i < 8; i++) {
      const mesh = this.bank.spawnCoinMesh();
      this.itemsGroup.add(mesh);
      this.coins.push({
        worldDist: 9 + i * 3.4,
        lane: i < 4 ? 1 : (i % 3),
        mesh,
        collected: false,
      });
    }
  }

  _spawnTrackChunk(worldDist) {
    const s = this.state;
    const safeLane = Math.floor(this._rand() * 3);
    const blockedLanes = [0, 1, 2].filter((l) => l !== safeLane);
    const obsLane = blockedLanes[Math.floor(this._rand() * blockedLanes.length)];

    let obsKind = 'lowBarrier';
    const r = this._rand();
    if (s.activePredatorKind === 'eagle' && r < 0.45) {
      obsKind = 'eagleDive';
    } else if (s.activePredatorKind === 'tiger' && r < 0.45) {
      obsKind = 'tigerPounce';
    } else if (s.activePredatorKind === 'dragon' && r < 0.48) {
      obsKind = 'dragonFlame';
    } else if (r < 0.54) {
      obsKind = 'lowBarrier';
    } else {
      obsKind = 'tallPillar';
    }

    const built = this.bank.createObstacleMesh(obsKind);
    this.itemsGroup.add(built.group);
    this.obstacles.push({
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

    const coinCount = 3 + Math.floor(this._rand() * 3);
    for (let i = 0; i < coinCount; i++) {
      const cMesh = this.bank.spawnCoinMesh();
      this.itemsGroup.add(cMesh);
      this.coins.push({
        worldDist: worldDist + i * 2.5 - 2.0,
        lane: safeLane,
        mesh: cMesh,
        collected: false,
      });
    }
  }

  _isRunInputAllowed() {
    return this.activeMode === 'runner' && (this.state.phase === 'running' || this.state.phase === 'sanctuaryApproaching');
  }

  _moveLeft() {
    if (!this._isRunInputAllowed()) return;
    if (this.state.lane > 0) this.state.lane -= 1;
  }

  _moveRight() {
    if (!this._isRunInputAllowed()) return;
    if (this.state.lane < 2) this.state.lane += 1;
  }

  _jump() {
    if (!this._isRunInputAllowed()) return;
    const s = this.state;
    if (s.isJumping) return;
    s.isJumping = true;
    s.jumpElapsed = 0;
    s.slideRemaining = 0;
    this._playHalilClip('Jump');
  }

  _slide() {
    if (!this._isRunInputAllowed()) return;
    const s = this.state;
    if (s.slideRemaining > 0.1) return;
    if (s.isJumping) {
      s.isJumping = false;
      s.jumpHeight = 0;
    }
    s.slideRemaining = 0.92;
    this._playHalilClip('Slide');
  }

  _emitSparks(pos, colorHex, count = 6) {
    for (let i = 0; i < count; i++) {
      const mat = new THREE.SpriteMaterial({
        map: this.world.glowTex,
        color: colorHex,
        transparent: true,
        opacity: 0.92,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const sp = new THREE.Sprite(mat);
      sp.position.copy(pos);
      sp.scale.set(0.42, 0.42, 1);
      this.scene.add(sp);
      this.sparks.push({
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

  _stepSimulation(dt, nowSec, nowMs) {
    const s = this.state;
    const isActive = s.phase === 'running' || s.phase === 'sanctuaryApproaching';

    if (this.bank.halilData) {
      this.bank.halilData.mixer.update(dt);
    }
    if (this.chaser && this.chaser.mixer) {
      this.chaser.mixer.update(dt * (isActive ? 1.25 : 0.72));
    }

    for (let i = this.sparks.length - 1; i >= 0; i--) {
      const sp = this.sparks[i];
      sp.life -= dt;
      sp.sprite.position.addScaledVector(sp.vel, dt);
      sp.vel.y -= 5.8 * dt;
      sp.sprite.material.opacity = Math.max(0, sp.life * 2.0);
      if (sp.life <= 0) {
        this.scene.remove(sp.sprite);
        sp.sprite.material.dispose();
        this.sparks.splice(i, 1);
      }
    }

    // Dragon breathing embers forward from behind toward Halil's heels
    if (s.activePredatorKind === 'dragon' && nowMs - this.lastEmberMs > 150) {
      this.lastEmberMs = nowMs;
      const origin = this.chaserGroup.position.clone().add(new THREE.Vector3(-0.18, 0.85, -0.45));
      this._emitSparks(origin, 0xff9238, 2);
    }

    if (!isActive) {
      this._positionSceneObjects(nowSec);
      return;
    }

    const speed = Math.min(24.5, 15.8 + s.distanceMeters * 0.011);
    s.distanceMeters += speed * dt;
    s.remainingRunSeconds = Math.max(0, s.remainingRunSeconds - dt);

    if (s.phase === 'running' && s.remainingRunSeconds <= SANCTUARY_WARN_SECONDS) {
      s.phase = 'sanctuaryApproaching';
      s.sanctuaryWorldDist = s.distanceMeters + Math.max(s.remainingRunSeconds * speed, 38);
      this.world.gate.visible = true;
    }

    const targetX = LANE_X[s.lane];
    s.laneVisualX += (targetX - s.laneVisualX) * (1 - Math.exp(-15 * dt));

    if (s.isJumping) {
      s.jumpElapsed += dt;
      const p = s.jumpElapsed / 0.68;
      if (p >= 1) {
        s.isJumping = false;
        s.jumpHeight = 0;
        if (s.slideRemaining <= 0) this._playHalilClip('Run');
      } else {
        s.jumpHeight = Math.sin(p * Math.PI) * 2.15;
      }
    }
    if (s.slideRemaining > 0) {
      s.slideRemaining = Math.max(0, s.slideRemaining - dt);
      if (s.slideRemaining === 0 && !s.isJumping) {
        this._playHalilClip('Run');
      }
    }

    s.stumbleFlash = Math.max(0, s.stumbleFlash - dt);
    s.shake = Math.max(0, s.shake - dt * 2.8);
    s.predatorProximity = Math.max(0.18, s.predatorProximity - dt * 0.035);

    while (
      this.nextSpawnDist < s.distanceMeters + 115 &&
      (s.sanctuaryWorldDist === null || this.nextSpawnDist < s.sanctuaryWorldDist - 24)
    ) {
      this._spawnTrackChunk(this.nextSpawnDist);
      this.nextSpawnDist += 17.5 + this._rand() * 7.5;
    }

    for (let i = this.obstacles.length - 1; i >= 0; i--) {
      const ob = this.obstacles[i];
      if (ob.mixer) ob.mixer.update(dt);
      if (ob.animate) ob.animate(nowSec);
      const dz = s.distanceMeters - ob.worldDist;

      if (ob.kind === 'tigerPounce' && !ob.pounced && dz > -22) {
        ob.pounced = true;
      }
      if (ob.pounced) {
        ob.lane += (ob.targetLane - ob.lane) * Math.min(1, dt * 6.0);
      }

      if (!ob.resolved && dz >= -0.95 && dz <= 0.95) {
        const obX = LANE_X[Math.round(ob.lane)] ?? 0;
        if (Math.abs(s.laneVisualX - obX) < 0.78) {
          const clearedByJump = ob.kind === 'lowBarrier' && s.jumpHeight > 0.72;
          const clearedBySlide =
            (ob.kind === 'eagleDive' || ob.kind === 'dragonFlame') && s.slideRemaining > 0.05;
          if (!clearedByJump && !clearedBySlide) {
            ob.resolved = true;
            s.stumbleFlash = 0.65;
            s.shake = 0.65;
            s.predatorProximity += 0.42;
            if (s.predatorProximity >= 0.98) {
              this._finishRun('caughtByBeast', 'caught');
              return;
            }
            this._postBridge({ type: 'event', name: 'stumble' });
          }
        }
      }

      if (dz > 1.8) {
        this.itemsGroup.remove(ob.mesh);
        this.obstacles.splice(i, 1);
      }
    }

    for (let i = this.coins.length - 1; i >= 0; i--) {
      const c = this.coins[i];
      const dz = s.distanceMeters - c.worldDist;
      if (!c.collected && dz >= -1.2 && dz <= 1.2) {
        const cx = LANE_X[c.lane];
        if (Math.abs(s.laneVisualX - cx) < 1.35 && s.jumpHeight < 2.2) {
          c.collected = true;
          s.coinsCollected += 1;
          this._emitSparks(c.mesh.position.clone().add(new THREE.Vector3(0, 0.5, 0)), 0xffe073, 6);
          this.itemsGroup.remove(c.mesh);
          this.coins.splice(i, 1);
          this._postBridge({ type: 'event', name: 'coin' });
          continue;
        }
      }
      if (dz > 1.8) {
        this.itemsGroup.remove(c.mesh);
        this.coins.splice(i, 1);
      }
    }

    if (s.sanctuaryWorldDist !== null && s.distanceMeters >= s.sanctuaryWorldDist) {
      this._finishRun('reachedSanctuary', 'sanctuary');
      return;
    }

    if (s.remainingRunSeconds <= 0 && s.phase !== 'sanctuaryApproaching') {
      this._finishRun('outOfTime', 'timeout');
      return;
    }

    this._positionSceneObjects(nowSec);
  }

  _positionSceneObjects(nowSec) {
    const s = this.state;
    const baseDist = s.distanceMeters;
    const anchorCurve = rawCurveX(baseDist);

    this.world.update(baseDist, nowSec);

    if (this.bank.halilData) {
      const { group: hg, portraitLight, headBone } = this.bank.halilData;
      const slideSquash = s.slideRemaining > 0 ? 0.86 : 1.0;
      hg.position.set(s.laneVisualX, s.jumpHeight, 0);
      hg.scale.set(1, slideSquash, 1);
      const bankTilt = ((LANE_X[s.lane] - s.laneVisualX) / 1.85) * 0.16;
      const targetYaw = s.phase === 'idleAtGate' ? Math.PI - 0.14 + Math.sin(nowSec * 0.85) * 0.12 : 0;
      this.halilYaw += (targetYaw - this.halilYaw) * 0.22;
      hg.rotation.set(0, this.halilYaw, -bankTilt);
      if (portraitLight) portraitLight.intensity = s.phase === 'idleAtGate' ? 1.15 : 0.45;
      hg.visible = true;
    }

    // ALL 5 chasing predators positioned in bottom-right foreground STRICTLY BEHIND Halil
    if (this.chaser) {
      const activeKind = this.chaserKind || s.activePredatorKind;
      const isAerial = activeKind === 'eagle' || activeKind === 'dragon';
      const beastZ = isAerial
        ? 2.08 - s.predatorProximity * 0.65
        : 2.15 - s.predatorProximity * 0.75;
      const worldBeastDist = baseDist - beastZ;
      const beastCurveX = rawCurveX(worldBeastDist) - anchorCurve;
      const bounce = isAerial
        ? 0.36 + Math.sin(nowSec * 4.8) * 0.12
        : Math.abs(Math.sin(nowSec * 9.5)) * 0.16;
      const sideOffset = isAerial ? 0.78 : 0.88;
      this.chaserGroup.position.set(
        beastCurveX + s.laneVisualX * 0.55 + sideOffset,
        bounce,
        beastZ,
      );
      this.chaserGroup.rotation.y = isAerial ? 0.22 : 0.24;
      this.chaserGroup.visible = true;
    }

    for (const c of this.coins) {
      const dz = baseDist - c.worldDist;
      const cx = rawCurveX(c.worldDist) - anchorCurve + LANE_X[c.lane];
      c.mesh.position.set(cx, 0.72 + Math.sin(nowSec * 4.2 + c.worldDist) * 0.14, dz);
      c.mesh.rotation.y = nowSec * 3.1 + c.worldDist * 0.4;
    }

    for (const ob of this.obstacles) {
      const dz = baseDist - ob.worldDist;
      const laneIdxFloat = Math.max(0, Math.min(2, ob.lane));
      const obOffset = (laneIdxFloat - 1) * LANE_X[2];
      const ox = rawCurveX(ob.worldDist) - anchorCurve + obOffset;
      ob.mesh.position.set(ox, 0, dz);
    }

    // Horizon Medrese clearly visible on the bridge ahead (~105m) before sanctuary countdown
    const effectiveGateDist =
      s.sanctuaryWorldDist !== null ? s.sanctuaryWorldDist : baseDist + 105;
    const gateDz = baseDist - effectiveGateDist;
    const gx = rawCurveX(effectiveGateDist) - anchorCurve;
    const nextGx = rawCurveX(effectiveGateDist + 6) - anchorCurve;
    this.world.gate.visible = true;
    this.world.gate.position.set(gx, 0, gateDz);
    this.world.gate.rotation.y = Math.atan2(gx - nextGx, 6);

    const shakeX = s.shake > 0 ? (Math.random() - 0.5) * 0.26 * s.shake : 0;
    const shakeY = s.shake > 0 ? (Math.random() - 0.5) * 0.22 * s.shake : 0;
    if (s.phase === 'idleAtGate') {
      this.camera.fov = 56;
      this.camera.updateProjectionMatrix();
      this.camera.position.set(0.10 + Math.sin(nowSec * 0.55) * 0.08, 1.98 + Math.cos(nowSec * 0.8) * 0.03, 4.95);
      this.camera.lookAt(0.02, 1.38, -2.5);
    } else {
      const sprintFov = 56 + Math.min(4.0, (s.distanceMeters / 300) * 4.0);
      if (Math.abs(this.camera.fov - sprintFov) > 0.05) {
        this.camera.fov = sprintFov;
        this.camera.updateProjectionMatrix();
      }
      const camX = s.laneVisualX * 0.84 + shakeX;
      const camY = 3.22 + s.jumpHeight * 0.25 + shakeY;
      this.camera.position.set(camX, camY, 6.15);
      const lookCurve = rawCurveX(baseDist + 15) - anchorCurve;
      this.camera.lookAt(s.laneVisualX * 0.72 + lookCurve * 0.18, 1.25, -15);
    }
  }

  _finishRun(finalPhase, eventName) {
    this.state.phase = finalPhase;
    this._playHalilClip('Idle');
    this._postBridge({ type: 'event', name: eventName });
    this._postBridge({
      type: 'finished',
      phase: finalPhase,
      distanceMeters: Math.round(this.state.distanceMeters),
      coinsCollected: this.state.coinsCollected,
      remainingRunSeconds: Math.floor(this.state.remainingRunSeconds),
      predatorKind: this.state.activePredatorKind,
    });
  }

  _loop(nowMs) {
    requestAnimationFrame((t) => this._loop(t));
    if (this.state.paused || this._lifecyclePaused) {
      this.lastFrameMs = nowMs;
      return;
    }
    const dt = Math.min(0.05, Math.max(0.001, (nowMs - this.lastFrameMs) / 1000));
    this.lastFrameMs = nowMs;

    if (this.activeMode === 'library' && this.libraryStage?.renderFrame(dt, nowMs / 1000)) return;
    this._stepSimulation(dt, nowMs / 1000, nowMs);
    this.renderer.render(this.scene, this.camera);

    if (nowMs - this.lastHudPostMs >= 95) {
      this.lastHudPostMs = nowMs;
      this._postHud(false);
    }
  }

  _postHud(force) {
    if (!force && !this.readyPosted) return;
    const s = this.state;
    if (!force && s.phase !== 'running' && s.phase !== 'sanctuaryApproaching') return;
    this._postBridge({
      type: 'hud',
      phase: s.phase,
      distanceMeters: Math.round(s.distanceMeters),
      remainingRunSeconds: Math.ceil(s.remainingRunSeconds),
      coinsCollected: s.coinsCollected,
      predatorKind: s.activePredatorKind,
    });
  }

  _postBridge(payload) {
    try {
      if (window.CuhelaBridge && typeof window.CuhelaBridge.postMessage === 'function') {
        window.CuhelaBridge.postMessage(JSON.stringify(payload));
      }
    } catch (_) {}
  }

  _bindResize() {
    window.addEventListener('resize', () => this._handleResize());
  }

  _handleResize() {
    const w = Math.max(1, window.innerWidth);
    const h = Math.max(1, window.innerHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.libraryStage?.resize(w, h);
    this.renderer.setSize(w, h, false);
  }

  _bindInput() {
    let startX = 0;
    let startY = 0;
    let tracked = false;

    const triggerSwipe = (dx, dy) => {
      if (!this._isRunInputAllowed()) return;
      if (Math.abs(dx) > Math.abs(dy)) {
        if (dx < 0) this._moveLeft();
        else this._moveRight();
      } else {
        if (dy < 0) this._jump();
        else this._slide();
      }
    };

    this.canvas.addEventListener('pointerdown', (e) => {
      startX = e.clientX;
      startY = e.clientY;
      tracked = true;
    });

    this.canvas.addEventListener('pointermove', (e) => {
      if (!tracked) return;
      const dx = e.clientX - startX;
      const dy = e.clientY - startY;
      if (Math.hypot(dx, dy) >= 26) {
        tracked = false;
        triggerSwipe(dx, dy);
      }
    });

    this.canvas.addEventListener('pointerup', (e) => {
      if (!tracked) return;
      tracked = false;
      if (!this._isRunInputAllowed()) return;
      const relX = e.clientX / Math.max(1, window.innerWidth);
      if (relX < 0.36) this._moveLeft();
      else if (relX > 0.64) this._moveRight();
      else this._jump();
    });

    window.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowLeft' || e.key === 'a') this._moveLeft();
      else if (e.key === 'ArrowRight' || e.key === 'd') this._moveRight();
      else if (e.key === 'ArrowUp' || e.key === 'w' || e.key === ' ') this._jump();
      else if (e.key === 'ArrowDown' || e.key === 's') this._slide();
    });
  }
}

const canvas = document.getElementById('runner-canvas');
const game = new CuhelaRunner3D(canvas);
window.CuhelaRunner = {
  startRun: (runSec, startMeters) => game.startRun(runSec, startMeters),
  resetToIdle: (runSec, startMeters) => game.resetToIdle(runSec, startMeters),
  setPaused: (paused) => game.setPaused(paused),
  setPreviewPredator: (kind) => game.setPreviewPredator(kind),
  getState: () => ({ ...game.state }),
};
game.libraryStage = attachLibraryToRunner(game, window.CuhelaRunner);
game.init().catch((err) => {
  console.error('CuhelaRunner3D init failed:', err);
});
