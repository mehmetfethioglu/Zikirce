export function bindRunnerInput({ canvas, canInput, onLeft, onRight, onJump, onSlide }) {
  let startX = 0;
  let startY = 0;
  let tracked = false;

  const triggerSwipe = (dx, dy) => {
    if (!canInput()) return;
    if (Math.abs(dx) > Math.abs(dy)) {
      if (dx < 0) onLeft();
      else onRight();
    } else {
      if (dy < 0) onJump();
      else onSlide();
    }
  };

  const onPointerDown = (e) => {
    startX = e.clientX;
    startY = e.clientY;
    tracked = true;
  };
  const onPointerMove = (e) => {
    if (!tracked) return;
    const dx = e.clientX - startX;
    const dy = e.clientY - startY;
    if (Math.hypot(dx, dy) >= 26) {
      tracked = false;
      triggerSwipe(dx, dy);
    }
  };
  const onPointerUp = (e) => {
    if (!tracked) return;
    tracked = false;
    if (!canInput()) return;
    const relX = e.clientX / Math.max(1, window.innerWidth);
    if (relX < 0.36) onLeft();
    else if (relX > 0.64) onRight();
    else onJump();
  };
  const onKeyDown = (e) => {
    if (e.key === 'ArrowLeft' || e.key === 'a') onLeft();
    else if (e.key === 'ArrowRight' || e.key === 'd') onRight();
    else if (e.key === 'ArrowUp' || e.key === 'w' || e.key === ' ') onJump();
    else if (e.key === 'ArrowDown' || e.key === 's') onSlide();
  };

  canvas.addEventListener('pointerdown', onPointerDown);
  canvas.addEventListener('pointermove', onPointerMove);
  canvas.addEventListener('pointerup', onPointerUp);
  window.addEventListener('keydown', onKeyDown);

  return () => {
    canvas.removeEventListener('pointerdown', onPointerDown);
    canvas.removeEventListener('pointermove', onPointerMove);
    canvas.removeEventListener('pointerup', onPointerUp);
    window.removeEventListener('keydown', onKeyDown);
  };
}

export function bindLifecycleAndResize({ canvas, onLifecycleChange, onContextLost, onResize }) {
  const onLost = (e) => {
    e.preventDefault();
    onContextLost();
  };
  const onRestored = () => onLifecycleChange(document.hidden);
  const onVisibility = () => onLifecycleChange(document.hidden);
  const onPageHide = () => onLifecycleChange(true);
  const onPageShow = () => onLifecycleChange(document.hidden);

  canvas.addEventListener('webglcontextlost', onLost);
  canvas.addEventListener('webglcontextrestored', onRestored);
  document.addEventListener('visibilitychange', onVisibility);
  window.addEventListener('pagehide', onPageHide);
  window.addEventListener('pageshow', onPageShow);
  window.addEventListener('resize', onResize);

  return () => {
    canvas.removeEventListener('webglcontextlost', onLost);
    canvas.removeEventListener('webglcontextrestored', onRestored);
    document.removeEventListener('visibilitychange', onVisibility);
    window.removeEventListener('pagehide', onPageHide);
    window.removeEventListener('pageshow', onPageShow);
    window.removeEventListener('resize', onResize);
  };
}
