"""Thread-safe parallel chunk runner with stop-event propagation for Cühela TTS."""

from __future__ import annotations

from concurrent.futures import CancelledError, FIRST_COMPLETED, Future, ThreadPoolExecutor, wait
import threading
from typing import Callable, Sequence, TypeVar

T = TypeVar("T")


def run_chunks_parallel(
    chunks: Sequence[list[T]],
    workers: int,
    process_chunk: Callable[[list[T]], None],
    on_chunk_done: Callable[[int], None],
    stop_event: threading.Event,
    stop_exc_types: tuple[type[BaseException], ...],
) -> None:
    """Process batch chunks across a bounded thread pool with clean early-stop."""
    if not chunks:
        return

    lock = threading.Lock()
    first_stop_exc: BaseException | None = None

    def _worker(chunk: list[T]) -> int:
        if stop_event.is_set():
            return 0
        process_chunk(chunk)
        return len(chunk)

    with ThreadPoolExecutor(max_workers=max(1, workers)) as executor:
        pending: set[Future[int]] = {executor.submit(_worker, ch) for ch in chunks}
        while pending:
            done, pending = wait(pending, return_when=FIRST_COMPLETED)
            for fut in done:
                try:
                    processed = fut.result()
                except CancelledError:
                    continue
                except stop_exc_types as exc:
                    stop_event.set()
                    with lock:
                        if first_stop_exc is None:
                            first_stop_exc = exc
                    for rem in pending:
                        rem.cancel()
                    continue
                if processed > 0 and not stop_event.is_set():
                    with lock:
                        on_chunk_done(processed)

    if first_stop_exc is not None:
        raise first_stop_exc
