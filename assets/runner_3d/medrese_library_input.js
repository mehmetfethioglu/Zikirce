/**
 * Binds touch/pointer drag, scroll-wheel and keyboard navigation to the 3D
 * Medrese bookshelf when active, keeping runner_game.js clean.
 */
export function bindMedreseLibraryInput(game, controller) {
  const canvas = game.canvas;
  const isLib = () => game.activeMode === 'library';

  canvas.addEventListener('pointerdown', (e) => {
    if (isLib()) controller.handlePointerDown(e);
  });

  canvas.addEventListener('pointermove', (e) => {
    if (isLib()) controller.handlePointerMove(e);
  });

  canvas.addEventListener('pointerup', (e) => {
    if (isLib()) controller.handlePointerUp(e, canvas.getBoundingClientRect());
  });

  canvas.addEventListener('pointercancel', () => {
    controller.cancelDrag();
  });

  canvas.addEventListener(
    'wheel',
    (e) => {
      if (!isLib()) return;
      e.preventDefault();
      controller.handleWheel(e.deltaY);
    },
    { passive: false },
  );

  window.addEventListener('keydown', (e) => {
    if (isLib()) controller.handleKeyDown(e.key);
  });
}
