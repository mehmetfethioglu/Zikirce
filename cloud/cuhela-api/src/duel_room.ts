import { errorResponse, jsonResponse, sanitizeNickname, toPublicPlayerId } from './utils';

export type DuelRoomStatus = 'waiting' | 'countdown' | 'playing' | 'finished' | 'expired';

export interface DuelPlayerState {
  playerId: string;
  publicId: string;
  nickname: string;
  activeIndex: number;
  letter: string;
  resolvedCount: number;
  correctCount: number;
  score: number;
  isFinished: boolean;
  finishedAtMs: number | null;
  updatedAtMs: number;
}

export interface DuelRoomSnapshot {
  roomCode: string;
  dateKey: string;
  seed: number;
  status: DuelRoomStatus;
  createdAtMs: number;
  expiresAtMs: number;
  startsAtMs: number | null;
  serverNowMs: number;
  players: DuelPlayerState[];
}

export interface StoredDuelRoom {
  roomCode: string;
  dateKey: string;
  seed: number;
  status: DuelRoomStatus;
  createdAtMs: number;
  expiresAtMs: number;
  startsAtMs: number | null;
  players: DuelPlayerState[];
}

export interface DuelProgressPayload {
  activeIndex?: unknown;
  letter?: unknown;
  resolvedCount?: unknown;
  correctCount?: unknown;
  score?: unknown;
  isFinished?: unknown;
  nickname?: unknown;
}

const LETTERS_27 = [
  'A', 'B', 'C', 'Ç', 'D', 'E', 'F', 'G', 'H',
  'I', 'İ', 'K', 'L', 'M', 'N', 'O', 'Ö', 'P',
  'R', 'S', 'Ş', 'T', 'U', 'Ü', 'V', 'Y', 'Z',
];

const ROOM_STORAGE_KEY = 'duel_room_state';
const ROOM_TTL_MS = 2 * 60 * 60 * 1000;
export const WAITING_TTL_MS = 60 * 1000;
export const COUNTDOWN_LEAD_MS = 3500;

export class DuelRoomCore {
  private state: StoredDuelRoom | null;

  constructor(initial: StoredDuelRoom | null = null) {
    this.state = initial;
  }

  get stored(): StoredDuelRoom | null {
    return this.state;
  }

  static sanitizeLetter(raw: unknown, activeIndex: number): string {
    if (typeof raw === 'string') {
      const trimmed = raw.trim().toLocaleUpperCase('tr-TR');
      if (trimmed.length > 0 && trimmed.length <= 2) return trimmed;
    }
    const clampedIdx = Math.max(0, Math.min(LETTERS_27.length - 1, activeIndex));
    return LETTERS_27[clampedIdx] ?? 'A';
  }

  async create(params: {
    roomCode: string;
    dateKey: string;
    seed: number;
    hostPlayerId: string;
    hostNickname: unknown;
    nowMs?: number;
  }): Promise<DuelRoomSnapshot> {
    const nowMs = params.nowMs ?? Date.now();
    const hostPublicId = await toPublicPlayerId(params.hostPlayerId);
    const host: DuelPlayerState = {
      playerId: params.hostPlayerId,
      publicId: hostPublicId,
      nickname: sanitizeNickname(params.hostNickname),
      activeIndex: 0,
      letter: 'A',
      resolvedCount: 0,
      correctCount: 0,
      score: 0,
      isFinished: false,
      finishedAtMs: null,
      updatedAtMs: nowMs,
    };

    this.state = {
      roomCode: params.roomCode,
      dateKey: params.dateKey,
      seed: params.seed,
      status: 'waiting',
      createdAtMs: nowMs,
      expiresAtMs: nowMs + WAITING_TTL_MS,
      startsAtMs: null,
      players: [host],
    };
    return this.snapshot(nowMs);
  }

  async join(params: {
    playerId: string;
    nickname: unknown;
    nowMs?: number;
  }): Promise<
    | { ok: true; snapshot: DuelRoomSnapshot }
    | { ok: false; code: 'ROOM_NOT_FOUND' | 'ROOM_FULL' | 'ROOM_EXPIRED'; status: number }
  > {
    const nowMs = params.nowMs ?? Date.now();
    if (!this.state) {
      return { ok: false, code: 'ROOM_NOT_FOUND', status: 404 };
    }

    this.advanceStatus(nowMs);
    if (this.state.status === 'expired') {
      return { ok: false, code: 'ROOM_EXPIRED', status: 410 };
    }

    const existing = this.state.players.find((p) => p.playerId === params.playerId);
    if (existing) {
      if (params.nickname !== undefined) {
        existing.nickname = sanitizeNickname(params.nickname);
      }
      this.advanceStatus(nowMs);
      return { ok: true, snapshot: this.snapshot(nowMs) };
    }

    if (this.state.players.length >= 2) {
      return { ok: false, code: 'ROOM_FULL', status: 409 };
    }

    const publicId = await toPublicPlayerId(params.playerId);
    const guest: DuelPlayerState = {
      playerId: params.playerId,
      publicId,
      nickname: sanitizeNickname(params.nickname),
      activeIndex: 0,
      letter: 'A',
      resolvedCount: 0,
      correctCount: 0,
      score: 0,
      isFinished: false,
      finishedAtMs: null,
      updatedAtMs: nowMs,
    };

    this.state.players.push(guest);
    this.state.status = 'countdown';
    this.state.startsAtMs = nowMs + COUNTDOWN_LEAD_MS;
    this.advanceStatus(nowMs);
    return { ok: true, snapshot: this.snapshot(nowMs) };
  }

  updateProgress(
    playerId: string,
    payload: DuelProgressPayload,
    nowMs = Date.now(),
  ): { ok: true; snapshot: DuelRoomSnapshot } | { ok: false; code: 'ROOM_NOT_FOUND' | 'FORBIDDEN'; status: number } {
    if (!this.state) {
      return { ok: false, code: 'ROOM_NOT_FOUND', status: 404 };
    }
    const player = this.state.players.find((p) => p.playerId === playerId);
    if (!player) {
      return { ok: false, code: 'FORBIDDEN', status: 403 };
    }

    this.advanceStatus(nowMs);

    const activeIndex =
      typeof payload.activeIndex === 'number' && Number.isFinite(payload.activeIndex)
        ? Math.max(0, Math.min(26, Math.trunc(payload.activeIndex)))
        : player.activeIndex;
    const resolvedCount =
      typeof payload.resolvedCount === 'number' && Number.isFinite(payload.resolvedCount)
        ? Math.max(player.resolvedCount, Math.min(27, Math.trunc(payload.resolvedCount)))
        : player.resolvedCount;
    const correctCount =
      typeof payload.correctCount === 'number' && Number.isFinite(payload.correctCount)
        ? Math.max(player.correctCount, Math.min(27, Math.trunc(payload.correctCount)))
        : player.correctCount;
    const score =
      typeof payload.score === 'number' && Number.isFinite(payload.score)
        ? Math.max(0, Math.min(25000, Math.trunc(payload.score)))
        : player.score;

    player.activeIndex = activeIndex;
    player.letter = DuelRoomCore.sanitizeLetter(payload.letter, activeIndex);
    player.resolvedCount = resolvedCount;
    player.correctCount = correctCount;
    player.score = score;
    if (payload.nickname !== undefined) {
      player.nickname = sanitizeNickname(payload.nickname);
    }
    if (payload.isFinished === true && !player.isFinished) {
      player.isFinished = true;
      player.finishedAtMs = nowMs;
    }
    player.updatedAtMs = nowMs;

    if (
      this.state.players.length >= 2 &&
      this.state.players.every((p) => p.isFinished)
    ) {
      this.state.status = 'finished';
    }

    return { ok: true, snapshot: this.snapshot(nowMs) };
  }

  getState(nowMs = Date.now()): DuelRoomSnapshot | null {
    if (!this.state) return null;
    this.advanceStatus(nowMs);
    return this.snapshot(nowMs);
  }

  private advanceStatus(nowMs: number): void {
    if (!this.state) return;
    const expiresAtMs = this.state.expiresAtMs ?? (this.state.createdAtMs + WAITING_TTL_MS);
    if (this.state.status === 'waiting' && nowMs >= expiresAtMs) {
      this.state.status = 'expired';
    }
    if (
      this.state.status === 'countdown' &&
      this.state.startsAtMs !== null &&
      nowMs >= this.state.startsAtMs
    ) {
      this.state.status = 'playing';
    }
    if (
      this.state.players.length >= 2 &&
      this.state.players.every((p) => p.isFinished)
    ) {
      this.state.status = 'finished';
    }
  }

  private snapshot(nowMs: number): DuelRoomSnapshot {
    const s = this.state!;
    return {
      roomCode: s.roomCode,
      dateKey: s.dateKey,
      seed: s.seed,
      status: s.status,
      createdAtMs: s.createdAtMs,
      expiresAtMs: s.expiresAtMs ?? (s.createdAtMs + WAITING_TTL_MS),
      startsAtMs: s.startsAtMs,
      serverNowMs: nowMs,
      players: s.players.map((p) => ({ ...p })),
    };
  }
}

export class DuelRoomObject {
  private readonly ctx: DurableObjectState;
  private core: DuelRoomCore | null = null;

  constructor(ctx: DurableObjectState, _env: Env) {
    this.ctx = ctx;
  }

  private async ensureLoaded(): Promise<DuelRoomCore> {
    if (!this.core) {
      const saved = await this.ctx.storage.get<StoredDuelRoom>(ROOM_STORAGE_KEY);
      this.core = new DuelRoomCore(saved ?? null);
    }
    return this.core;
  }

  private async persistAndScheduleCleanup(core: DuelRoomCore): Promise<void> {
    if (!core.stored) return;
    await this.ctx.storage.put(ROOM_STORAGE_KEY, core.stored);
    await this.ctx.storage.setAlarm(Date.now() + ROOM_TTL_MS);
  }

  private broadcast(snapshot: DuelRoomSnapshot): void {
    const msg = JSON.stringify({ type: 'room_state', room: snapshot });
    for (const ws of this.ctx.getWebSockets()) {
      try {
        ws.send(msg);
      } catch {
        // Ignore stale WebSocket
      }
    }
  }

  async alarm(): Promise<void> {
    this.core = new DuelRoomCore(null);
    await this.ctx.storage.deleteAll();
  }

  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);
    const core = await this.ensureLoaded();

    if (request.method === 'POST' && url.pathname === '/create') {
      const body = (await request.json()) as {
        roomCode: string;
        dateKey: string;
        seed: number;
        playerId: string;
        nickname?: unknown;
      };
      const snapshot = await core.create({
        roomCode: body.roomCode,
        dateKey: body.dateKey,
        seed: body.seed,
        hostPlayerId: body.playerId,
        hostNickname: body.nickname,
      });
      await this.persistAndScheduleCleanup(core);
      this.broadcast(snapshot);
      return jsonResponse({ room: snapshot });
    }

    if (request.method === 'POST' && url.pathname === '/join') {
      const body = (await request.json()) as { playerId: string; nickname?: unknown };
      const res = await core.join({ playerId: body.playerId, nickname: body.nickname });
      if (!res.ok) {
        const msg =
          res.code === 'ROOM_EXPIRED'
            ? 'Bu düello linkinin 1 dakikalık süresi doldu. Yeni oda kurabilirsin.'
            : res.code === 'ROOM_FULL'
              ? 'Bu düello odası dolu.'
              : 'Düello odası bulunamadı.';
        return errorResponse(res.code, msg, res.status);
      }
      await this.persistAndScheduleCleanup(core);
      this.broadcast(res.snapshot);
      return jsonResponse({ room: res.snapshot });
    }

    if (request.method === 'POST' && url.pathname === '/progress') {
      const body = (await request.json()) as DuelProgressPayload & { playerId: string };
      const res = core.updateProgress(body.playerId, body);
      if (!res.ok) {
        return errorResponse(res.code, 'Düello ilerlemesi güncellenemedi.', res.status);
      }
      await this.persistAndScheduleCleanup(core);
      this.broadcast(res.snapshot);
      return jsonResponse({ room: res.snapshot });
    }

    if (request.method === 'GET' && url.pathname === '/state') {
      const snap = core.getState();
      if (!snap) {
        return errorResponse('ROOM_NOT_FOUND', 'Düello odası bulunamadı.', 404);
      }
      return jsonResponse({ room: snap });
    }

    if (request.method === 'GET' && url.pathname === '/ws') {
      if (request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') {
        return errorResponse('UPGRADE_REQUIRED', 'WebSocket upgrade required', 426);
      }
      const playerId = request.headers.get('X-Duel-Player-Id') ?? '';
      if (!playerId) {
        return errorResponse('UNAUTHORIZED', 'Missing duel player id', 401);
      }
      const snap = core.getState();
      if (!snap) {
        return errorResponse('ROOM_NOT_FOUND', 'Düello odası bulunamadı.', 404);
      }
      const pair = new WebSocketPair();
      const client = pair[0];
      const server = pair[1];
      this.ctx.acceptWebSocket(server, [playerId]);
      server.send(JSON.stringify({ type: 'room_state', room: snap }));
      return new Response(null, { status: 101, webSocket: client });
    }

    return errorResponse('NOT_FOUND', 'Unknown duel room route', 404);
  }

  async webSocketMessage(ws: WebSocket, message: string | ArrayBuffer): Promise<void> {
    if (typeof message !== 'string') return;
    let parsed: { type?: string } & DuelProgressPayload;
    try {
      parsed = JSON.parse(message) as { type?: string } & DuelProgressPayload;
    } catch {
      return;
    }
    if (parsed.type === 'ping') {
      ws.send(JSON.stringify({ type: 'pong', serverNowMs: Date.now() }));
      return;
    }
    if (parsed.type !== 'progress') return;
    const tags = this.ctx.getTags(ws);
    const playerId = tags[0];
    if (!playerId) return;
    const core = await this.ensureLoaded();
    const res = core.updateProgress(playerId, parsed);
    if (!res.ok) return;
    await this.persistAndScheduleCleanup(core);
    this.broadcast(res.snapshot);
  }

  async webSocketClose(ws: WebSocket): Promise<void> {
    try {
      ws.close();
    } catch {
      // Already closed
    }
  }
}
