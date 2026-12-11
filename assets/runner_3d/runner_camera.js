import { LANE_X } from './scene_world.js';
import { rawCurveX } from './curved_road_ribbon.js';

export function updateHalilPose(halilData, state, currentYaw, nowSec) {
  if (!halilData) return currentYaw;
  const { group: hg, portraitLight } = halilData;
  const slideSquash = state.slideRemaining > 0 ? 0.86 : 1.0;
  hg.position.set(state.laneVisualX, state.jumpHeight, 0);
  hg.scale.set(1, slideSquash, 1);

  const bankTilt = ((LANE_X[state.lane] - state.laneVisualX) / 1.85) * 0.16;
  const targetYaw =
    state.phase === 'idleAtGate' ? Math.PI - 0.14 + Math.sin(nowSec * 0.85) * 0.12 : 0;
  const nextYaw = currentYaw + (targetYaw - currentYaw) * 0.22;
  hg.rotation.set(0, nextYaw, -bankTilt);
  if (portraitLight) {
    portraitLight.intensity = state.phase === 'idleAtGate' ? 1.15 : 0.45;
  }
  hg.visible = true;
  return nextYaw;
}

export function updateMedreseGate(gate, baseDist, anchorCurve, sanctuaryWorldDist) {
  const effectiveGateDist = sanctuaryWorldDist !== null ? sanctuaryWorldDist : baseDist + 105;
  const gateDz = baseDist - effectiveGateDist;
  const gx = rawCurveX(effectiveGateDist) - anchorCurve;
  const nextGx = rawCurveX(effectiveGateDist + 6) - anchorCurve;
  gate.visible = true;
  gate.position.set(gx, 0, gateDz);
  gate.rotation.y = Math.atan2(gx - nextGx, 6);
}

export function updateRunnerCamera(camera, state, baseDist, anchorCurve, nowSec) {
  const shakeX = state.shake > 0 ? (Math.random() - 0.5) * 0.26 * state.shake : 0;
  const shakeY = state.shake > 0 ? (Math.random() - 0.5) * 0.22 * state.shake : 0;
  if (state.phase === 'idleAtGate') {
    camera.fov = 56;
    camera.updateProjectionMatrix();
    camera.position.set(
      0.08 + Math.sin(nowSec * 0.55) * 0.07,
      1.66 + Math.cos(nowSec * 0.8) * 0.03,
      4.45,
    );
    camera.lookAt(0.02, 1.12, -2.5);
    return;
  }

  const sprintFov = 56 + Math.min(4.0, (state.distanceMeters / 300) * 4.0);
  if (Math.abs(camera.fov - sprintFov) > 0.05) {
    camera.fov = sprintFov;
    camera.updateProjectionMatrix();
  }
  const camX = state.laneVisualX * 0.84 + shakeX;
  const camY = 2.86 + state.jumpHeight * 0.20 + shakeY;
  camera.position.set(camX, camY, 5.75);
  const lookCurve = rawCurveX(baseDist + 15) - anchorCurve;
  camera.lookAt(state.laneVisualX * 0.72 + lookCurve * 0.18, 1.06, -15);
}
