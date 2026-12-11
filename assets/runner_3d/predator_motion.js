import { rawCurveSlope, rawCurveX } from './curved_road_ribbon.js';

export function computePredatorAnimRate(kind, speed, proximity, isActive) {
  const speedRatio = Math.max(0, Math.min(1, (speed - 15.8) / 8.7));
  if (kind === 'eagle' || kind === 'dragon') {
    return isActive ? 1.38 + speedRatio * 0.28 + proximity * 0.12 : 0.82;
  }
  return isActive ? 1.18 + speedRatio * 0.34 + proximity * 0.12 : 0.72;
}

export function updateChaserMotion(
  chaserGroup,
  chaser,
  state,
  baseDist,
  anchorCurve,
  nowSec,
  dt,
) {
  const activeKind = (chaser && chaser.kind) || state.activePredatorKind;
  const isAerial = activeKind === 'eagle' || activeKind === 'dragon';
  const clipDur = (chaser && chaser.clipDuration) || 0.8;
  const phase =
    chaser && chaser.action
      ? ((chaser.action.time % clipDur) / clipDur) * Math.PI * 2
      : nowSec * 10;

  const beastZ =
    (isAerial
      ? 2.02 - state.predatorProximity * 0.62
      : 2.12 - state.predatorProximity * 0.72) +
    (isAerial ? 0 : Math.cos(phase) * 0.08);

  const worldBeastDist = baseDist - beastZ;
  const beastCurveX = rawCurveX(worldBeastDist) - anchorCurve;
  const curveSlope = rawCurveSlope(worldBeastDist);
  const curveYaw = Math.atan2(-curveSlope, 1);

  const targetX = beastCurveX + state.laneVisualX * 0.62 + (isAerial ? 0.72 : 0.78);
  const ud = chaserGroup.userData;
  if (typeof ud.smoothX !== 'number') ud.smoothX = targetX;
  ud.smoothX += (targetX - ud.smoothX) * (1 - Math.exp(-8.5 * Math.max(0.001, dt)));
  const curX = ud.smoothX;

  const steerDx = targetX - curX;
  const steerYaw = Math.max(-0.32, Math.min(0.32, -steerDx * 0.45));

  let y;
  let rotX;
  let rotZ;
  if (isAerial) {
    y = 0.44 + Math.sin(phase - 0.8) * 0.14;
    rotX = -0.06 - state.predatorProximity * 0.08;
    rotZ = -steerYaw * 0.75 - curveSlope * 1.1;
  } else {
    y = 0;
    rotX = Math.sin(phase - 0.4) * 0.025;
    rotZ = -steerYaw * 0.35 - curveSlope * 0.45;
  }

  chaserGroup.position.set(curX, y, beastZ);
  chaserGroup.rotation.set(rotX, curveYaw + steerYaw + 0.10, rotZ);
  chaserGroup.visible = true;
}
