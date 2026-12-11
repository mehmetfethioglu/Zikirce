import * as THREE from './vendor/three.module.min.js';
import { createWorldEnvironment } from './scene_world.js';
import { rawCurveX } from './curved_road_ribbon.js';
import { RunnerAssetBank } from './model_loader.js';
import { attachLibraryToRunner } from './medrese_bookshelf_controller.js';
import { computePredatorAnimRate, updateChaserMotion } from './predator_motion.js';
import { createRunnerPhysics } from './runner_physics.js';
import { bindLifecycleAndResize, bindRunnerInput } from './runner_input.js';
import { updateHalilPose, updateMedreseGate, updateRunnerCamera } from './runner_camera.js';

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
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
    const isApple = /iPhone|iPad|iPod/i.test(navigator.userAgent || '');
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, isApple ? 1.5 : 2.0));
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.15;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;

    this._lifecyclePaused = Boolean(document.hidden);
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
    this.physics = createRunnerPhysics({ scene: this.scene, itemsGroup: this.itemsGroup, bank: this.bank, world: this.world });

    this.lastFrameMs = 0;
    this.lastHudPostMs = 0;
    this.lastEmberMs = 0;
    this._lastDt = 0.016;
    this.readyPosted = false;
    this.activeMode = 'runner';
    this.libraryStage = null;
    this.halilYaw = Math.PI;

    this._unbindLifecycle = bindLifecycleAndResize({
      canvas,
      onLifecycleChange: (paused) => {
        this._lifecyclePaused = Boolean(paused);
        if (!this._lifecyclePaused) this.lastFrameMs = performance.now();
      },
      onContextLost: () => {
        this._lifecyclePaused = true;
        this._postBridge({ type: 'contextLost' });
      },
      onResize: () => this._handleResize(),
    });
    this._unbindInput = bindRunnerInput({
      canvas,
      canInput: () => this._isRunInputAllowed(),
      onLeft: () => this._moveLeft(),
      onRight: () => this._moveRight(),
      onJump: () => this._jump(),
      onSlide: () => this._slide(),
    });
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
      this.startRun(Number(params.get('sec') || '25'), Number(params.get('dist') || '0'));
    } else if (params.get('mode') === 'library') {
      this.libraryStage?.enterDemo();
    }

    this._postBridge({ type: 'ready' });
    this.readyPosted = true;
    this.lastFrameMs = performance.now();
    requestAnimationFrame((t) => this._loop(t));
  }

  _playHalilClip(name) {
    if (!this.bank.halilData || this.activeClipName === name) return;
    const { clips } = this.bank.halilData;
    const nextAction = clips[name] || clips.Run || clips.Idle;
    const prevAction = clips[this.activeClipName];
    if (!nextAction) return;
    nextAction.reset();
    const scales = { Jump: 1.68, Slide: 1.25, Run: 1.36 };
    nextAction.setEffectiveTimeScale(scales[name] ?? 1.0);
    nextAction.play();
    if (prevAction && prevAction !== nextAction) prevAction.crossFadeTo(nextAction, 0.14, true);
    this.activeClipName = name;
  }

  _ensureChaser(kind) {
    if (this.chaserKind === kind && this.chaser) return;
    const desired = this.bank.predators.has(kind) ? kind : 'wolf';
    if (this.chaser && this.chaserKind === desired) return;
    while (this.chaserGroup.children.length > 0) this.chaserGroup.remove(this.chaserGroup.children[0]);
    const inst = this.bank.instantiatePredator(desired);
    if (inst) {
      this.chaser = inst;
      this.chaserKind = desired;
      this.chaserGroup.add(inst.group);
    }
  }

  _predatorForMeters(totalMeters) {
    if (this.state.previewPredatorOverride) return this.state.previewPredatorOverride;
    const cyc = ((totalMeters % 900) + 900) % 900;
    let selected = 'wolf';
    for (const [kind, threshold] of PREDATOR_THRESHOLDS) {
      if (cyc >= threshold) selected = kind;
    }
    return selected;
  }

  resetToIdle(runSeconds = 30, startingTotalMeters = 0) {
    this.physics.reset(2026);
    const s = this.state;
    Object.assign(s, {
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
      startingTotalMeters,
      remainingRunSeconds: Math.max(5, runSeconds),
      maxRunSeconds: Math.max(5, runSeconds),
      coinsCollected: 0,
      predatorProximity: 0.24,
      activePredatorKind: this._predatorForMeters(startingTotalMeters),
      sanctuaryWorldDist: null,
    });
    this.world.gate.visible = true;
    this.physics.spawnIdleShowcaseCoins();
    this._playHalilClip('Idle');
    this._ensureChaser(s.activePredatorKind);
    this._postHud(true);
  }

  startRun(runSeconds = 30, startingTotalMeters = 0) {
    this.resetToIdle(runSeconds, startingTotalMeters);
    this.state.phase = 'running';
    this.physics.setSeed(Date.now() ^ (startingTotalMeters + 97));
    this.physics.setNextSpawnDist(20);
    this.physics.spawnTrackChunk(20, this.state.activePredatorKind);
    this._playHalilClip('Run');
    this._postHud(true);
  }

  setPaused(paused) {
    this.state.paused = Boolean(paused);
    if (!this.state.paused && !this._lifecyclePaused) this.lastFrameMs = performance.now();
  }

  setPreviewPredator(kind) {
    this.state.previewPredatorOverride = kind || null;
    if (kind) {
      this.state.activePredatorKind = kind;
      this._ensureChaser(kind);
    }
  }

  _isRunInputAllowed() {
    return this.activeMode === 'runner' && (this.state.phase === 'running' || this.state.phase === 'sanctuaryApproaching');
  }

  _moveLeft() { if (this.state.lane > 0) this.state.lane -= 1; }
  _moveRight() { if (this.state.lane < 2) this.state.lane += 1; }

  _jump() {
    const s = this.state;
    if (s.isJumping) return;
    s.isJumping = true;
    s.jumpElapsed = 0;
    s.slideRemaining = 0;
    this._playHalilClip('Jump');
  }

  _slide() {
    const s = this.state;
    if (s.slideRemaining > 0.1) return;
    if (s.isJumping) {
      s.isJumping = false;
      s.jumpHeight = 0;
    }
    s.slideRemaining = 0.92;
    this._playHalilClip('Slide');
  }

  _stepSimulation(dt, nowSec, nowMs) {
    const s = this.state;
    const isActive = s.phase === 'running' || s.phase === 'sanctuaryApproaching';
    const currentSpeed = isActive ? Math.min(24.5, 15.8 + s.distanceMeters * 0.011) : 15.8;
    this._lastDt = dt;

    if (this.bank.halilData) {
      if (this.activeClipName === 'Run' && this.bank.halilData.clips?.Run) {
        this.bank.halilData.clips.Run.setEffectiveTimeScale(1.14 + Math.max(0, (currentSpeed - 15.8) / 8.7) * 0.24);
      }
      this.bank.halilData.mixer.update(dt);
    }
    if (this.chaser?.mixer) {
      this.chaser.mixer.update(dt * computePredatorAnimRate(this.chaserKind || s.activePredatorKind, currentSpeed, s.predatorProximity, isActive));
    }
    this.physics.stepSparks(dt);

    if (s.activePredatorKind === 'dragon' && nowMs - this.lastEmberMs > 150) {
      this.lastEmberMs = nowMs;
      this.physics.emitSparks(this.chaserGroup.position.clone().add(new THREE.Vector3(-0.18, 0.85, -0.45)), 0xff9238, 2);
    }
    if (!isActive) return this._positionSceneObjects(nowSec);

    s.distanceMeters += currentSpeed * dt;
    s.remainingRunSeconds = Math.max(0, s.remainingRunSeconds - dt);
    if (s.phase === 'running' && s.remainingRunSeconds <= SANCTUARY_WARN_SECONDS) {
      s.phase = 'sanctuaryApproaching';
      s.sanctuaryWorldDist = s.distanceMeters + Math.max(s.remainingRunSeconds * currentSpeed, 38);
      this.world.gate.visible = true;
    }

    const res = this.physics.stepActiveRun(dt, nowSec, s, {
      onLandRun: () => this._playHalilClip('Run'),
      onCaught: () => this._finishRun('caughtByBeast', 'caught'),
      onStumble: () => this._postBridge({ type: 'event', name: 'stumble' }),
      onCoin: () => this._postBridge({ type: 'event', name: 'coin' }),
    });
    if (res === 'caught') return;
    if (s.sanctuaryWorldDist !== null && s.distanceMeters >= s.sanctuaryWorldDist) return this._finishRun('reachedSanctuary', 'sanctuary');
    if (s.remainingRunSeconds <= 0 && s.phase !== 'sanctuaryApproaching') return this._finishRun('outOfTime', 'timeout');
    this._positionSceneObjects(nowSec);
  }

  _positionSceneObjects(nowSec) {
    const s = this.state;
    const baseDist = s.distanceMeters;
    const anchorCurve = rawCurveX(baseDist);
    this.world.update(baseDist, nowSec);
    this.halilYaw = updateHalilPose(this.bank.halilData, s, this.halilYaw, nowSec);
    if (this.chaser) updateChaserMotion(this.chaserGroup, this.chaser, s, baseDist, anchorCurve, nowSec, this._lastDt);
    this.physics.positionItems(baseDist, anchorCurve, nowSec);
    updateMedreseGate(this.world.gate, baseDist, anchorCurve, s.sanctuaryWorldDist);
    updateRunnerCamera(this.camera, s, baseDist, anchorCurve, nowSec);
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
      if (window.CuhelaBridge?.postMessage) window.CuhelaBridge.postMessage(JSON.stringify(payload));
    } catch (_) {}
  }

  _handleResize() {
    const w = Math.max(1, window.innerWidth);
    const h = Math.max(1, window.innerHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.libraryStage?.resize(w, h);
    this.renderer.setSize(w, h, false);
  }

  dispose() {
    this._unbindInput?.();
    this._unbindLifecycle?.();
    this.physics.dispose();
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
game.init().catch((err) => console.error('CuhelaRunner3D init failed:', err));
