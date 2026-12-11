import * as THREE from './vendor/three.module.min.js';

const ROAD_HALF_WIDTH = 3.45;
const SLICE_STEP = 1.5;
const SLICE_ROWS = 126;
const SLICE_COLS = 5;
const CURB_DEPTH = -0.72;
const UV_METERS_PER_TILE = 5.0;

export function rawCurveX(worldDist) {
  return Math.sin(worldDist * 0.022) * 4.1 + Math.cos(worldDist * 0.011) * 2.2;
}

export function rawCurveSlope(worldDist) {
  return Math.cos(worldDist * 0.022) * 4.1 * 0.022 - Math.sin(worldDist * 0.011) * 2.2 * 0.011;
}

function buildStripMesh(rows, cols, mat, receiveShadow) {
  const vertCount = rows * cols;
  const pos = new Float32Array(vertCount * 3);
  const norm = new Float32Array(vertCount * 3);
  const uv = new Float32Array(vertCount * 2);
  const indices = new Uint16Array((rows - 1) * (cols - 1) * 6);
  for (let i = 0; i < vertCount; i++) norm[i * 3 + 1] = 1;
  let k = 0;
  for (let r = 0; r < rows - 1; r++) {
    for (let c = 0; c < cols - 1; c++) {
      const a = r * cols + c;
      const b = a + 1;
      const d = a + cols;
      const e = d + 1;
      indices[k++] = a;
      indices[k++] = b;
      indices[k++] = d;
      indices[k++] = b;
      indices[k++] = e;
      indices[k++] = d;
    }
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage));
  geo.setAttribute('normal', new THREE.BufferAttribute(norm, 3).setUsage(THREE.DynamicDrawUsage));
  geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2).setUsage(THREE.DynamicDrawUsage));
  geo.setIndex(new THREE.BufferAttribute(indices, 1));
  const mesh = new THREE.Mesh(geo, mat);
  mesh.frustumCulled = false;
  mesh.castShadow = false;
  mesh.receiveShadow = receiveShadow;
  return { mesh, pos, norm, uv, geo };
}

export function createCurvedRoadRibbon(bank, scene) {
  const deck = buildStripMesh(SLICE_ROWS, SLICE_COLS, bank.getMaterial('MAT_ROAD', false), true);
  const leftCurb = buildStripMesh(SLICE_ROWS, 2, bank.getMaterial('MAT_TRIM_STONE', false), true);
  const rightCurb = buildStripMesh(SLICE_ROWS, 2, bank.getMaterial('MAT_TRIM_STONE', false), true);
  scene.add(deck.mesh);
  scene.add(leftCurb.mesh);
  scene.add(rightCurb.mesh);

  return {
    update(totalDist) {
      const baseAnchor = rawCurveX(totalDist);
      const startRow = Math.floor(totalDist / SLICE_STEP) - 8;
      for (let i = 0; i < SLICE_ROWS; i++) {
        const station = (startRow + i) * SLICE_STEP;
        const centerX = rawCurveX(station) - baseAnchor;
        const localZ = totalDist - station;
        const slope = rawCurveSlope(station);
        const invLen = 1 / Math.hypot(slope, 1);
        const rx = invLen;
        const rz = slope * invLen;
        const vCoord = -(station / UV_METERS_PER_TILE);

        for (let c = 0; c < SLICE_COLS; c++) {
          const t = c / (SLICE_COLS - 1);
          const lat = (t - 0.5) * 2 * ROAD_HALF_WIDTH;
          const idx = i * SLICE_COLS + c;
          deck.pos[idx * 3] = centerX + lat * rx;
          deck.pos[idx * 3 + 1] = 0.002;
          deck.pos[idx * 3 + 2] = localZ + lat * rz;
          deck.uv[idx * 2] = t;
          deck.uv[idx * 2 + 1] = vCoord;
        }

        const lx = centerX - ROAD_HALF_WIDTH * rx;
        const lz = localZ - ROAD_HALF_WIDTH * rz;
        const rxEdge = centerX + ROAD_HALF_WIDTH * rx;
        const rzEdge = localZ + ROAD_HALF_WIDTH * rz;

        const li = i * 2;
        leftCurb.pos[li * 3] = lx;
        leftCurb.pos[li * 3 + 1] = CURB_DEPTH;
        leftCurb.pos[li * 3 + 2] = lz;
        leftCurb.pos[(li + 1) * 3] = lx;
        leftCurb.pos[(li + 1) * 3 + 1] = 0.002;
        leftCurb.pos[(li + 1) * 3 + 2] = lz;
        leftCurb.norm[li * 3] = leftCurb.norm[(li + 1) * 3] = -rx;
        leftCurb.norm[li * 3 + 1] = leftCurb.norm[(li + 1) * 3 + 1] = 0;
        leftCurb.norm[li * 3 + 2] = leftCurb.norm[(li + 1) * 3 + 2] = -rz;
        leftCurb.uv[li * 2] = 0;
        leftCurb.uv[li * 2 + 1] = vCoord;
        leftCurb.uv[(li + 1) * 2] = 0.25;
        leftCurb.uv[(li + 1) * 2 + 1] = vCoord;

        rightCurb.pos[li * 3] = rxEdge;
        rightCurb.pos[li * 3 + 1] = 0.002;
        rightCurb.pos[li * 3 + 2] = rzEdge;
        rightCurb.pos[(li + 1) * 3] = rxEdge;
        rightCurb.pos[(li + 1) * 3 + 1] = CURB_DEPTH;
        rightCurb.pos[(li + 1) * 3 + 2] = rzEdge;
        rightCurb.norm[li * 3] = rightCurb.norm[(li + 1) * 3] = rx;
        rightCurb.norm[li * 3 + 1] = rightCurb.norm[(li + 1) * 3 + 1] = 0;
        rightCurb.norm[li * 3 + 2] = rightCurb.norm[(li + 1) * 3 + 2] = rz;
        rightCurb.uv[li * 2] = 0.25;
        rightCurb.uv[li * 2 + 1] = vCoord;
        rightCurb.uv[(li + 1) * 2] = 0;
        rightCurb.uv[(li + 1) * 2 + 1] = vCoord;
      }

      for (const s of [deck, leftCurb, rightCurb]) {
        s.geo.attributes.position.needsUpdate = true;
        s.geo.attributes.uv.needsUpdate = true;
        if (s !== deck) s.geo.attributes.normal.needsUpdate = true;
      }
    },
  };
}
