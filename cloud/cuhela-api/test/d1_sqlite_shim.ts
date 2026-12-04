import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { timingSafeEqual as nodeTimingSafeEqual } from 'node:crypto';

const loadNodeBuiltin = createRequire(__filename);
const { DatabaseSync } = loadNodeBuiltin('node:sqlite') as {
  DatabaseSync: new (path: string) => {
    exec(sql: string): void;
    prepare(sql: string): {
      run(...args: unknown[]): { changes: number; lastInsertRowid: number };
      get(...args: unknown[]): Record<string, unknown> | undefined;
      all(...args: unknown[]): Record<string, unknown>[];
    };
    close(): void;
  };
};

export function installWebCryptoShim(): void {
  const cryptoObj = (globalThis as unknown as {
    crypto: { subtle: Record<string, unknown> };
  }).crypto;
  const subtle = cryptoObj.subtle;
  if (typeof subtle.timingSafeEqual !== 'function') {
    subtle.timingSafeEqual = (a: ArrayBufferView | ArrayBuffer, b: ArrayBufferView | ArrayBuffer): boolean => {
      const viewA = ArrayBuffer.isView(a)
        ? new Uint8Array(a.buffer, a.byteOffset, a.byteLength)
        : new Uint8Array(a);
      const viewB = ArrayBuffer.isView(b)
        ? new Uint8Array(b.buffer, b.byteOffset, b.byteLength)
        : new Uint8Array(b);
      if (viewA.byteLength !== viewB.byteLength) return false;
      return nodeTimingSafeEqual(viewA, viewB);
    };
  }
}

class SqlitePreparedShim {
  constructor(
    private readonly db: ReturnType<typeof createSqliteDb>,
    private readonly sql: string,
    private readonly params: unknown[] = [],
  ) {}

  bind(...values: unknown[]): D1PreparedStatement {
    return new SqlitePreparedShim(this.db, this.sql, values) as unknown as D1PreparedStatement;
  }

  async first<T = unknown>(colName?: string): Promise<T | null> {
    const row = this.db.prepare(this.sql).get(...this.params);
    if (!row) return null;
    if (colName) return (row[colName] as T) ?? null;
    return row as T;
  }

  async run<T = Record<string, unknown>>(): Promise<D1Result<T>> {
    const info = this.db.prepare(this.sql).run(...this.params);
    return {
      success: true,
      results: [],
      meta: {
        duration: 0,
        changes: info.changes,
        last_row_id: Number(info.lastInsertRowid),
        changed_db: info.changes > 0,
        size_after: 0,
        rows_read: 0,
        rows_written: info.changes,
      },
    } as D1Result<T>;
  }

  async all<T = Record<string, unknown>>(): Promise<D1Result<T>> {
    const rows = this.db.prepare(this.sql).all(...this.params);
    return {
      success: true,
      results: rows as T[],
      meta: {
        duration: 0,
        changes: 0,
        last_row_id: 0,
        changed_db: false,
        size_after: 0,
        rows_read: rows.length,
        rows_written: 0,
      },
    } as D1Result<T>;
  }

  async raw<T = unknown[]>(): Promise<T[]> {
    const rows = this.db.prepare(this.sql).all(...this.params);
    return rows.map((r) => Object.values(r)) as T[];
  }
}

function createSqliteDb() {
  return new DatabaseSync(':memory:');
}

export function createTestD1Database(): D1Database {
  const db = createSqliteDb();
  const migrationsDir = path.resolve(__dirname, '..', '..', 'migrations');
  const files = fs
    .readdirSync(migrationsDir)
    .filter((f) => f.endsWith('.sql'))
    .sort();
  for (const file of files) {
    const sql = fs.readFileSync(path.join(migrationsDir, file), 'utf8');
    db.exec(sql);
  }

  const d1 = {
    prepare(sql: string) {
      return new SqlitePreparedShim(db, sql) as unknown as D1PreparedStatement;
    },
    async batch<T = unknown>(statements: D1PreparedStatement[]): Promise<D1Result<T>[]> {
      const results: D1Result<T>[] = [];
      for (const stmt of statements) {
        results.push(await stmt.run<T>());
      }
      return results;
    },
    async exec(sql: string): Promise<D1ExecResult> {
      db.exec(sql);
      return { count: 1, duration: 0 };
    },
    withSession() {
      return d1;
    },
    async dump(): Promise<ArrayBuffer> {
      return new ArrayBuffer(0);
    },
  };
  return d1 as unknown as D1Database;
}

export function createTestEnv(
  db: D1Database,
  overrides: Record<string, unknown> = {},
): Env {
  return {
    DB: db,
    CONTENT_BUCKET: {} as R2Bucket,
    APP_ENV: 'production',
    MAX_SYNC_BYTES: '65536',
    APP_STORE_URL: '',
    APPLE_CLIENT_IDS: 'com.akarworks.cuhela',
    GOOGLE_CLIENT_IDS:
      '896895765486-aq5hn2hcocc8k80i7pacpa3svihthfa1.apps.googleusercontent.com,896895765486-2nni4tg6jaoqk2p4fmamnni5hi4tld2f.apps.googleusercontent.com',
    ...overrides,
  } as unknown as Env;
}
