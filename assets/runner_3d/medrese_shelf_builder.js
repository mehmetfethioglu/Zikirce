import * as THREE from './vendor/three.module.min.js';

export const BOOK_SPACING_X = 0.28;

export function createSharedShelfAssets() {
  return {
    plankGeo: new THREE.BoxGeometry(3.16, 0.085, 0.52),
    plankMat: new THREE.MeshStandardMaterial({ color: 0x6b4326, roughness: 0.68 }),
    plankTrimGeo: new THREE.BoxGeometry(3.16, 0.022, 0.025),
    plankTrimMat: new THREE.MeshStandardMaterial({ color: 0xe2b65a, metalness: 0.55, roughness: 0.36 }),
    plateGeo: new THREE.PlaneGeometry(1.95, 0.21),
    coverGeo: new THREE.BoxGeometry(0.032, 0.72, 0.36),
    spineGeo: new THREE.BoxGeometry(0.228, 0.72, 0.045),
    pagesGeo: new THREE.BoxGeometry(0.176, 0.695, 0.335),
    ribGeo: new THREE.BoxGeometry(0.236, 0.022, 0.022),
    ribMat: new THREE.MeshStandardMaterial({ color: 0xe2b45e, metalness: 0.55, roughness: 0.34 }),
    ribbonMat: new THREE.MeshStandardMaterial({ color: 0xc23a2f, emissive: 0x4d0d08, roughness: 0.52 }),
    ribbonGeo: new THREE.BoxGeometry(0.04, 0.22, 0.022),
    lockGlassGeo: new THREE.BoxGeometry(3.04, 0.84, 0.04),
    lockGlassMat: new THREE.MeshStandardMaterial({ color: 0x162b34, transparent: true, opacity: 0.44, roughness: 0.25 }),
    lockBarGeo: new THREE.BoxGeometry(3.08, 0.08, 0.06),
    lockBarMat: new THREE.MeshStandardMaterial({ color: 0xe2b45e, metalness: 0.65, roughness: 0.30 }),
  };
}

export function buildShelfEntry(index, shelf, totalShelves, textures, assets, shelvesRoot) {
  const group = new THREE.Group();
  const disposableMaterials = [];

  const plank = new THREE.Mesh(assets.plankGeo, assets.plankMat);
  plank.userData = { kind: 'shelf', packId: shelf.packId, shelfIdx: index };
  group.add(plank);

  const plankTrim = new THREE.Mesh(assets.plankTrimGeo, assets.plankTrimMat);
  plankTrim.position.set(0, 0.036, 0.28);
  plankTrim.userData = plank.userData;
  group.add(plankTrim);

  const plateMat = new THREE.MeshBasicMaterial({ map: textures.getPlate(shelf, index, totalShelves) });
  disposableMaterials.push(plateMat);
  const plate = new THREE.Mesh(assets.plateGeo, plateMat);
  plate.position.set(0, -0.005, 0.295);
  plate.userData = plank.userData;
  group.add(plate);

  const booksRow = new THREE.Group();
  booksRow.position.set(0, 0.41, 0.02);
  group.add(booksRow);

  const pageEdgeMat = new THREE.MeshStandardMaterial({
    map: textures.getPageEdge(),
    emissive: new THREE.Color(0x3a2e1c),
    emissiveIntensity: 0.28,
    roughness: 0.88,
  });
  disposableMaterials.push(pageEdgeMat);

  const unlockedCoverMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(shelf.accentHex || '#21756D').multiplyScalar(0.88),
    roughness: 0.62,
    metalness: 0.06,
  });
  const lockedCoverMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color('#2b4856').multiplyScalar(0.90),
    roughness: 0.68,
    metalness: 0.06,
  });
  disposableMaterials.push(unlockedCoverMat, lockedCoverMat);

  const bookEntries = [];
  const books = shelf.books || [];
  for (let i = 0; i < books.length; i++) {
    const book = books[i];
    const spineTex = textures.getSpine(shelf, book);
    const spineMat = new THREE.MeshStandardMaterial({
      map: spineTex,
      emissiveMap: spineTex,
      emissive: new THREE.Color(0xffffff),
      emissiveIntensity: book.isCurrent ? 0.34 : 0.20,
      roughness: 0.52,
      metalness: 0.10,
    });
    disposableMaterials.push(spineMat);

    const bookGroup = new THREE.Group();
    const hScale = 0.90 + ((i * 37) % 6) * 0.03;
    const baseZ = book.isCurrent ? 0.14 : 0.0;
    const baseTiltZ = book.isCurrent ? 0 : (((i % 3) - 1) * 0.018);

    const meta = {
      kind: 'book', packId: shelf.packId, shelfIdx: index,
      sessionIndex: book.sessionIndex, sessionNumber: book.sessionNumber,
      sessionKey: book.sessionKey, unlocked: book.unlocked,
      isCurrent: book.isCurrent, baseZ, bookRoot: bookGroup,
    };

    const sideCoverMat = book.unlocked ? unlockedCoverMat : lockedCoverMat;
    const leftCover = new THREE.Mesh(assets.coverGeo, sideCoverMat);
    leftCover.position.set(-0.098, 0, 0);
    const rightCover = new THREE.Mesh(assets.coverGeo, sideCoverMat);
    rightCover.position.set(0.098, 0, 0);
    const spineMesh = new THREE.Mesh(assets.spineGeo, spineMat);
    spineMesh.position.set(0, 0, 0.165);
    const pagesMesh = new THREE.Mesh(assets.pagesGeo, pageEdgeMat);
    pagesMesh.position.set(0, 0.008, -0.005);

    const bookParts = [leftCover, rightCover, spineMesh, pagesMesh];
    for (const ry of [0.28, 0.22, -0.24, -0.30]) {
      const rib = new THREE.Mesh(assets.ribGeo, assets.ribMat);
      rib.position.set(0, ry, 0.185);
      bookParts.push(rib);
    }
    if (book.isCurrent) {
      const ribbon = new THREE.Mesh(assets.ribbonGeo, assets.ribbonMat);
      ribbon.position.set(0.062, -0.22, 0.195);
      bookParts.push(ribbon);
    }
    for (const part of bookParts) {
      part.userData = meta;
      bookGroup.add(part);
    }

    bookGroup.userData = meta;
    bookGroup.scale.set(1, hScale, 1);
    bookGroup.position.set(i * BOOK_SPACING_X, (hScale - 1) * 0.36, baseZ);
    bookGroup.rotation.z = baseTiltZ;
    booksRow.add(bookGroup);
    bookEntries.push({ mesh: bookGroup, baseZ, baseX: i * BOOK_SPACING_X, baseTiltZ });
  }

  if (!shelf.unlocked) {
    const glass = new THREE.Mesh(assets.lockGlassGeo, assets.lockGlassMat);
    glass.position.set(0, 0.46, 0.25);
    glass.userData = { kind: 'lockedShelf', packId: shelf.packId, shelfIdx: index };
    const bar = new THREE.Mesh(assets.lockBarGeo, assets.lockBarMat);
    bar.position.set(0, 0.46, 0.27);
    bar.userData = glass.userData;
    group.add(glass, bar);
  }

  shelvesRoot.add(group);
  return { index, packId: shelf.packId, group, booksRow, bookEntries, disposableMaterials };
}

export function disposeShelfEntry(shelvesRoot, entry) {
  shelvesRoot.remove(entry.group);
  for (const m of entry.disposableMaterials) m.dispose();
}
