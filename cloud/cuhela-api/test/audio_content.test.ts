import test from 'node:test';
import assert from 'node:assert/strict';

import {
  handleAudioClip,
  resetAudioIndexCacheForTest,
} from '../src/handlers/content';

class MockEdgeCache {
  private readonly store = new Map<string, Response>();

  async match(req: Request): Promise<Response | undefined> {
    return this.store.get(req.url)?.clone();
  }

  async put(req: Request, res: Response): Promise<void> {
    this.store.set(req.url, res.clone());
  }
}

function makeFakeBucket(objects: Record<string, Uint8Array>) {
  let indexReads = 0;
  const bucket = {
    async get(key: string, opts?: { range?: { offset: number; length: number } }) {
      if (key.endsWith('.idx.json')) indexReads += 1;
      const bytes = objects[key];
      if (!bytes) return null;
      const slice = opts?.range
        ? bytes.slice(opts.range.offset, opts.range.offset + opts.range.length)
        : bytes;
      return {
        key,
        size: slice.byteLength,
        httpEtag: `"${key}"`,
        body: slice,
        async text() {
          return new TextDecoder().decode(slice);
        },
        async json() {
          return JSON.parse(new TextDecoder().decode(slice));
        },
      };
    },
  } as unknown as R2Bucket;
  return { bucket, getIndexReads: () => indexReads };
}

test('handleAudioClip serves sharded v2 range reads, caches index & immutable responses, and handles 304/404', async () => {
  resetAudioIndexCacheForTest();
  const edgeCache = new MockEdgeCache();
  (globalThis as unknown as { caches: { default: MockEdgeCache } }).caches = {
    default: edgeCache,
  };

  const p0 = new Uint8Array([10, 11, 12, 13, 14, 15]);
  const p1 = new Uint8Array([20, 21, 22, 23, 24, 25]);
  const idxJson = JSON.stringify({
    v: 2,
    p: ['cuhela_audio_v2_p0.bin', 'cuhela_audio_v2_p1.bin'],
    c: {
      'w/nur_01234567': [0, 1, 3],
      'm/vakit_89abcdef': [1, 2, 4],
    },
  });
  const { bucket, getIndexReads } = makeFakeBucket({
    'cuhela_audio_v2.idx.json': new TextEncoder().encode(idxJson),
    'cuhela_audio_v2_p0.bin': p0,
    'cuhela_audio_v2_p1.bin': p1,
  });
  const env = { CONTENT_BUCKET: bucket } as unknown as Env;
  const pending: Promise<unknown>[] = [];
  const ctx = {
    waitUntil(p: Promise<unknown>) {
      pending.push(p);
    },
    passThroughOnException() {},
  } as unknown as ExecutionContext;

  const r1 = await handleAudioClip(
    new Request('https://cuhela-api.example/v1/content/audio/w/nur_01234567.m4a?v=2'),
    env,
    ctx,
    'w',
    'nur_01234567.m4a',
  );
  await Promise.all(pending);
  assert.equal(r1.status, 200);
  assert.equal(r1.headers.get('Content-Type'), 'audio/mp4');
  assert.equal(r1.headers.get('Cache-Control'), 'public, max-age=31536000, immutable');
  assert.equal(r1.headers.get('ETag'), '"audio-v2-w-nur_01234567"');
  assert.deepEqual(new Uint8Array(await r1.arrayBuffer()), new Uint8Array([11, 12, 13]));

  const r2 = await handleAudioClip(
    new Request('https://cuhela-api.example/v1/content/audio/m/vakit_89abcdef.m4a?v=2'),
    env,
    ctx,
    'm',
    'vakit_89abcdef.m4a',
  );
  await Promise.all(pending);
  assert.equal(r2.status, 200);
  assert.deepEqual(new Uint8Array(await r2.arrayBuffer()), new Uint8Array([22, 23, 24, 25]));
  assert.equal(getIndexReads(), 1);

  const r304 = await handleAudioClip(
    new Request('https://cuhela-api.example/v1/content/audio/w/nur_01234567.m4a?v=2', {
      headers: { 'If-None-Match': '"audio-v2-w-nur_01234567"' },
    }),
    env,
    ctx,
    'w',
    'nur_01234567.m4a',
  );
  assert.equal(r304.status, 304);

  const r404 = await handleAudioClip(
    new Request('https://cuhela-api.example/v1/content/audio/w/yok_00000000.m4a?v=2'),
    env,
    ctx,
    'w',
    'yok_00000000.m4a',
  );
  assert.equal(r404.status, 404);
});
