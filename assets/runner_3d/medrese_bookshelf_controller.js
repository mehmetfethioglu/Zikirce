import * as THREE from './vendor/three.module.min.js';
import { createMedreseHallRoom } from './medrese_hall_geometry.js';
import { createDemoLibraryPayload, LibraryTextureBank } from './medrese_book_textures.js';
import { bindMedreseLibraryInput } from './medrese_library_input.js';
import {
  BOOK_SPACING_X,
  buildShelfEntry,
  createSharedShelfAssets,
  disposeShelfEntry,
} from './medrese_shelf_builder.js';

const SHELF_PITCH_Y = 0.98;
const CENTER_SHELF_Y = 1.76;
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

export class MedreseBookshelfController {
  constructor({ glowTex, sandstoneTex, postBridge, playHalilClip }) {
    this.postBridge = postBridge;
    this.playHalilClip = playHalilClip;

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x6b5842);
    this.scene.fog = new THREE.FogExp2(0x6b5842, 0.006);
    this.camera = new THREE.PerspectiveCamera(58, 1, 0.2, 55);

    this.room = createMedreseHallRoom(glowTex, sandstoneTex);
    this.scene.add(this.room.group);
    this.halilAnchor = new THREE.Group();
    this.scene.add(this.halilAnchor);

    this.shelvesRoot = new THREE.Group();
    this.room.bookshelfAnchor.add(this.shelvesRoot);

    this.textures = new LibraryTextureBank();
    this.assets = createSharedShelfAssets();
    this.raycaster = new THREE.Raycaster();
    this.ndc = new THREE.Vector2();

    this.shelves = [];
    this.shelfScrolls = new Map();
    this.activePool = new Map();
    this.shelfFloat = 0;
    this.targetShelfFloat = 0;
    this.lastEmittedShelfIdx = -1;

    this.halilGroup = null;
    this.walkElapsed = 0;
    this.isWalkingIn = false;
    this.activeSelectAnim = null;
    this.wobbleAnim = null;
    this.drag = { active: false, startX: 0, startY: 0, prevX: 0, prevY: 0, axis: null };

    this.layout = this._computeLayout();
    this.camera.position.set(0.0, this.layout.cameraY, this.layout.cameraZ);
    this.camera.lookAt(0.0, this.layout.lookAtY, -1.68);
  }

  _computeLayout() {
    const aspect = Math.max(0.4, this.camera.aspect || 0.462);
    const halfTanY = Math.tan(THREE.MathUtils.degToRad(this.camera.fov * 0.5));
    const halfTanX = halfTanY * aspect;
    const cameraZ = clamp(2.65 / halfTanX - 1.68, 5.20, 6.95);
    const cameraX = 0.58;
    const cameraY = 2.24;
    const lookAtX = -0.10;
    const lookAtY = 2.48;
    const standZ = this.room.halilStandPos.z;
    const visHalfXAtHalil = (cameraZ - standZ) * halfTanX;
    const standX = -clamp(visHalfXAtHalil * 0.46, 0.62, 1.02);
    return {
      cameraX,
      cameraY,
      cameraZ,
      lookAtX,
      lookAtY,
      standPos: new THREE.Vector3(standX, this.room.halilStandPos.y, standZ),
    };
  }

  enter(payload, halilGroup) {
    this.layout = this._computeLayout();
    this.halilGroup = halilGroup || null;
    if (this.halilGroup) {
      this.halilAnchor.add(this.halilGroup);
      this.halilGroup.visible = true;
      this.halilGroup.scale.setScalar(0.84);
      this.halilGroup.rotation.set(0, -0.42, 0);
      this.halilGroup.position.copy(this.room.halilStartPos);
      this.walkElapsed = 0;
      this.isWalkingIn = true;
      this.playHalilClip('Run');
    }
    this.activeSelectAnim = null;
    this.wobbleAnim = null;
    this.updatePayload(payload, true);
  }

  exit(runnerScene, halilGroup) {
    this.isWalkingIn = false;
    this.activeSelectAnim = null;
    this.wobbleAnim = null;
    const hg = halilGroup || this.halilGroup;
    if (hg && runnerScene) {
      runnerScene.add(hg);
      hg.scale.setScalar(1.0);
      hg.rotation.set(0, 0, 0);
      hg.position.set(0, 0, 0);
      hg.visible = true;
    }
    this.halilGroup = null;
    this.playHalilClip('Idle');
  }

  updatePayload(payload, resetFocus = false) {
    if (!payload || !Array.isArray(payload.shelves)) return;
    this.shelves = payload.shelves;
    const idx = this._findShelfIndex(payload.focusedPackId);
    if (resetFocus || this.activePool.size === 0) {
      this.shelfFloat = idx;
      this.targetShelfFloat = idx;
      this.lastEmittedShelfIdx = idx;
    } else if (idx !== this.lastEmittedShelfIdx) {
      this.targetShelfFloat = idx;
    }
    for (const sh of this.shelves) {
      if (!this.shelfScrolls.has(sh.packId) || resetFocus) {
        this.shelfScrolls.set(sh.packId, this._defaultBookScroll(sh));
      }
    }
    this._clearAllPool();
    this._syncVisibleWindow();
    const focused = this.shelves[Math.round(this.targetShelfFloat)];
    if (focused) this.room.setAccentColor(focused.accentHex);
  }

  focusShelf(packId) {
    const idx = this._findShelfIndex(packId);
    this.targetShelfFloat = idx;
    this.lastEmittedShelfIdx = idx;
    const sh = this.shelves[idx];
    if (sh) {
      this.shelfScrolls.set(sh.packId, this._defaultBookScroll(sh));
      this.room.setAccentColor(sh.accentHex);
    }
  }

  resize(w, h) {
    this.camera.aspect = Math.max(0.4, w / Math.max(1, h));
    this.camera.updateProjectionMatrix();
    this.layout = this._computeLayout();
    if (this.halilGroup && !this.isWalkingIn) {
      this.halilGroup.position.copy(this.layout.standPos);
    }
  }

  _findShelfIndex(packId) {
    const i = this.shelves.findIndex((s) => s.packId === packId);
    return i >= 0 ? i : 0;
  }

  _defaultBookScroll(shelf) {
    const cur = (shelf.books || []).findIndex((b) => b.isCurrent);
    return cur >= 0 ? cur : 0;
  }

  _maxBookScroll(shelf) {
    return Math.max(0, (shelf.books ? shelf.books.length : 1) - 1);
  }

  _clearAllPool() {
    for (const entry of this.activePool.values()) disposeShelfEntry(this.shelvesRoot, entry);
    this.activePool.clear();
  }

  _syncVisibleWindow() {
    if (this.shelves.length === 0) return;
    const centerIdx = Math.round(clamp(this.shelfFloat, 0, this.shelves.length - 1));
    const minIdx = Math.max(0, centerIdx - 2);
    const maxIdx = Math.min(this.shelves.length - 1, centerIdx + 2);
    for (const [idx, entry] of this.activePool.entries()) {
      if (idx < minIdx || idx > maxIdx) {
        disposeShelfEntry(this.shelvesRoot, entry);
        this.activePool.delete(idx);
      }
    }
    for (let i = minIdx; i <= maxIdx; i++) {
      if (!this.activePool.has(i)) {
        this.activePool.set(i, buildShelfEntry(i, this.shelves[i], this.shelves.length, this.textures, this.assets, this.shelvesRoot));
      }
    }
  }

  step(dt, nowSec, halilMixer) {
    if (halilMixer) halilMixer.update(dt);
    if (this.isWalkingIn && this.halilGroup) {
      this.walkElapsed += dt;
      const t = clamp(this.walkElapsed / 0.85, 0, 1);
      this.halilGroup.position.lerpVectors(this.room.halilStartPos, this.layout.standPos, 1 - Math.pow(1 - t, 3));
      if (t >= 1) {
        this.isWalkingIn = false;
        this.playHalilClip('Idle');
      }
    }
    for (const l of this.room.lanterns) {
      const s = 1.05 + Math.sin(nowSec * 5.2 + l.phaseOffset) * 0.14;
      l.halo.scale.set(s, s, 1);
    }
    if (!this.drag.active) {
      this.shelfFloat += (this.targetShelfFloat - this.shelfFloat) * clamp(dt * 11, 0, 1);
    }
    this._syncVisibleWindow();

    for (const [idx, entry] of this.activePool.entries()) {
      const y = CENTER_SHELF_Y - (idx - this.shelfFloat) * SHELF_PITCH_Y;
      entry.group.position.set(0, y, 0);
      entry.group.visible = y >= 0.42 && y <= 2.45;
      const shelf = this.shelves[idx];
      const bookScroll = clamp(this.shelfScrolls.get(shelf.packId) ?? 0, 0, this._maxBookScroll(shelf));
      entry.booksRow.position.x = -bookScroll * BOOK_SPACING_X;

      for (const b of entry.bookEntries) {
        b.mesh.visible = Math.abs(b.baseX + entry.booksRow.position.x) <= 1.34;
        let zOffset = b.baseZ + (b.mesh.userData.isCurrent ? Math.sin(nowSec * 3.1) * 0.025 : 0);
        b.mesh.rotation.x = 0;
        b.mesh.rotation.z = b.baseTiltZ || 0;
        if (this.activeSelectAnim?.mesh === b.mesh) {
          this.activeSelectAnim.t += dt;
          const k = clamp(this.activeSelectAnim.t / 0.22, 0, 1);
          zOffset = b.baseZ + 0.42 * (1 - Math.pow(1 - k, 3));
          b.mesh.rotation.x = -0.18 * k;
          if (k >= 1 && !this.activeSelectAnim.fired) {
            this.activeSelectAnim.fired = true;
            this.postBridge({
              type: 'library', action: 'bookSelected',
              packId: b.mesh.userData.packId, sessionIndex: b.mesh.userData.sessionIndex,
              sessionNumber: b.mesh.userData.sessionNumber, sessionKey: b.mesh.userData.sessionKey,
            });
          }
        }
        if (this.wobbleAnim?.mesh === b.mesh) {
          this.wobbleAnim.t += dt;
          const k = clamp(this.wobbleAnim.t / 0.28, 0, 1);
          b.mesh.rotation.z = (b.baseTiltZ || 0) + Math.sin(k * Math.PI * 6) * 0.12 * (1 - k);
          if (k >= 1) this.wobbleAnim = null;
        }
        b.mesh.position.z = zOffset;
      }
    }
    this.camera.position.set(
      this.layout.cameraX + Math.sin(nowSec * 0.45) * 0.03,
      this.layout.cameraY + Math.cos(nowSec * 0.6) * 0.02,
      this.layout.cameraZ,
    );
    this.camera.lookAt(this.layout.lookAtX, this.layout.lookAtY, -1.68);
  }

  render(renderer) { renderer.render(this.scene, this.camera); }
  cancelDrag() { this.drag.active = false; }

  handlePointerDown(e) {
    this.drag = { active: true, startX: e.clientX, startY: e.clientY, prevX: e.clientX, prevY: e.clientY, axis: null };
  }

  handlePointerMove(e) {
    if (!this.drag.active) return;
    if (!this.drag.axis && Math.hypot(e.clientX - this.drag.startX, e.clientY - this.drag.startY) >= 14) {
      this.drag.axis = Math.abs(e.clientY - this.drag.startY) >= Math.abs(e.clientX - this.drag.startX) ? 'v' : 'h';
    }
    const dx = e.clientX - this.drag.prevX;
    const dy = e.clientY - this.drag.prevY;
    this.drag.prevX = e.clientX;
    this.drag.prevY = e.clientY;
    if (this.drag.axis === 'v' && this.shelves.length > 0) {
      this.shelfFloat = clamp(this.shelfFloat - dy * 0.008, -0.2, this.shelves.length - 0.8);
      this.targetShelfFloat = this.shelfFloat;
    } else if (this.drag.axis === 'h' && this.shelves.length > 0) {
      const sh = this.shelves[Math.round(clamp(this.shelfFloat, 0, this.shelves.length - 1))];
      if (sh) this.shelfScrolls.set(sh.packId, clamp((this.shelfScrolls.get(sh.packId) ?? 0) - dx * 0.015, 0, this._maxBookScroll(sh)));
    }
  }

  handlePointerUp(e, rect) {
    if (!this.drag.active) return;
    const wasTap = this.drag.axis === null;
    this.drag.active = false;
    if (!wasTap) {
      if (this.drag.axis === 'v' && this.shelves.length > 0) this._commitShelfFocus(Math.round(clamp(this.shelfFloat, 0, this.shelves.length - 1)));
      return;
    }
    this._handleTap(e.clientX, e.clientY, rect);
  }

  handleWheel(deltaY) {
    if (this.shelves.length > 0) this._commitShelfFocus(Math.round(clamp(this.targetShelfFloat + (deltaY > 0 ? 1 : -1), 0, this.shelves.length - 1)));
  }

  handleKeyDown(key) {
    if (this.shelves.length === 0) return;
    const idx = Math.round(clamp(this.targetShelfFloat, 0, this.shelves.length - 1));
    if (key === 'ArrowUp') this._commitShelfFocus(Math.max(0, idx - 1));
    else if (key === 'ArrowDown') this._commitShelfFocus(Math.min(this.shelves.length - 1, idx + 1));
    else if (key === 'ArrowLeft' || key === 'ArrowRight') {
      const sh = this.shelves[idx];
      if (sh) this.shelfScrolls.set(sh.packId, clamp((this.shelfScrolls.get(sh.packId) ?? 0) + (key === 'ArrowRight' ? 1 : -1), 0, this._maxBookScroll(sh)));
    }
  }

  _commitShelfFocus(index) {
    if (this.shelves.length === 0) return;
    const c = clamp(index, 0, this.shelves.length - 1);
    this.targetShelfFloat = c;
    const shelf = this.shelves[c];
    if (!shelf) return;
    this.room.setAccentColor(shelf.accentHex);
    if (c !== this.lastEmittedShelfIdx) {
      this.lastEmittedShelfIdx = c;
      this.postBridge({ type: 'library', action: 'shelfFocused', packId: shelf.packId });
    }
  }

  _handleTap(clientX, clientY, rect) {
    this.ndc.set(((clientX - rect.left) / Math.max(1, rect.width)) * 2 - 1, -((clientY - rect.top) / Math.max(1, rect.height)) * 2 + 1);
    this.raycaster.setFromCamera(this.ndc, this.camera);
    const hit = this.raycaster.intersectObjects(this.shelvesRoot.children, true).find((h) => h.object?.visible && h.object.userData?.kind);
    if (!hit) return;
    const d = hit.object.userData;
    const focusedIdx = Math.round(clamp(this.targetShelfFloat, 0, Math.max(0, this.shelves.length - 1)));
    if (d.shelfIdx !== undefined && d.shelfIdx !== focusedIdx) return this._commitShelfFocus(d.shelfIdx);
    if (d.kind === 'lockedShelf') return this.postBridge({ type: 'library', action: 'lockedShelfTapped', packId: d.packId });
    if (d.kind === 'book') {
      const targetMesh = d.bookRoot || hit.object;
      if (!d.unlocked) {
        this.wobbleAnim = { mesh: targetMesh, t: 0 };
        this.postBridge({ type: 'library', action: 'lockedBookTapped', packId: d.packId, sessionIndex: d.sessionIndex, sessionNumber: d.sessionNumber });
      } else {
        this.activeSelectAnim = { mesh: targetMesh, t: 0, fired: false };
      }
    }
  }
}

export function attachLibraryToRunner(game, runnerApi) {
  const controller = new MedreseBookshelfController({
    glowTex: game.world.glowTex, sandstoneTex: game.world.sandstoneTex,
    postBridge: (p) => game._postBridge(p), playHalilClip: (n) => game._playHalilClip(n),
  });
  bindMedreseLibraryInput(game, controller);
  const parse = (p) => (typeof p === 'string' ? JSON.parse(p) : p);
  Object.assign(runnerApi, {
    enterMedreseLibrary: (p) => { game.activeMode = 'library'; controller.enter(parse(p), game.bank.halilData?.group); },
    updateMedreseLibrary: (p) => controller.updatePayload(parse(p)),
    focusMedreseShelf: (packId) => controller.focusShelf(packId),
    exitMedreseLibrary: () => { game.activeMode = 'runner'; controller.exit(game.scene, game.bank.halilData?.group); },
  });
  return {
    room: controller.room,
    enterDemo: () => runnerApi.enterMedreseLibrary(createDemoLibraryPayload()),
    resize: (w, h) => controller.resize(w, h),
    renderFrame: (dt, nowSec) => {
      controller.step(dt, nowSec, game.bank.halilData?.mixer);
      controller.render(game.renderer);
      return true;
    },
  };
}
