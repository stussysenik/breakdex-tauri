// @ts-check

/**
 * Sync engine — bidirectional sync between local SQLite and Phoenix API.
 * Local-first: works fully offline, syncs when server is reachable.
 */

import { getDb, uuid } from "./db.js";

/** @type {string} */
const CLIENT_ID = localStorage.getItem("breakdex_client_id") || (() => {
  const id = uuid();
  localStorage.setItem("breakdex_client_id", id);
  return id;
})();

/**
 * @typedef {Object} SyncConfig
 * @property {string} serverUrl - Base URL of the Phoenix API (e.g., "http://localhost:4000")
 */

/**
 * @typedef {Object} SyncChange
 * @property {string} entity_id
 * @property {string} entity_table
 * @property {string} action - "create" | "update" | "delete"
 * @property {Record<string, any>} payload
 * @property {string} client_id
 * @property {string} timestamp
 */

/**
 * Get the last sync timestamp
 * @returns {string | null}
 */
function getLastSync() {
  return localStorage.getItem("breakdex_last_sync");
}

/**
 * Set the last sync timestamp
 * @param {string} ts
 */
function setLastSync(ts) {
  localStorage.setItem("breakdex_last_sync", ts);
}

/**
 * Record a local change for future sync
 * @param {string} entityId
 * @param {string} entityTable
 * @param {string} action
 * @param {Record<string, any>} payload
 */
export async function trackChange(entityId, entityTable, action, payload) {
  const d = await getDb();

  // Ensure sync_changes table exists (created lazily)
  await d.execute(`
    CREATE TABLE IF NOT EXISTS sync_changes (
      id TEXT PRIMARY KEY,
      entity_id TEXT NOT NULL,
      entity_table TEXT NOT NULL,
      action TEXT NOT NULL,
      payload TEXT NOT NULL,
      client_id TEXT NOT NULL,
      created_at TEXT NOT NULL DEFAULT (datetime('now')),
      synced INTEGER NOT NULL DEFAULT 0
    )
  `);

  await d.execute(
    `INSERT INTO sync_changes (id, entity_id, entity_table, action, payload, client_id)
     VALUES ($1, $2, $3, $4, $5, $6)`,
    [uuid(), entityId, entityTable, action, JSON.stringify(payload), CLIENT_ID]
  );
}

/**
 * Get unsynced local changes
 * @returns {Promise<SyncChange[]>}
 */
async function getUnsyncedChanges() {
  const d = await getDb();
  try {
    /** @type {Array<{id: string, entity_id: string, entity_table: string, action: string, payload: string, client_id: string, created_at: string}>} */
    const rows = await d.select(
      "SELECT * FROM sync_changes WHERE synced = 0 ORDER BY created_at ASC"
    );
    return rows.map((r) => ({
      entity_id: r.entity_id,
      entity_table: r.entity_table,
      action: r.action,
      payload: JSON.parse(r.payload),
      client_id: r.client_id,
      timestamp: r.created_at,
    }));
  } catch {
    return []; // Table doesn't exist yet
  }
}

/**
 * Mark local changes as synced
 */
async function markSynced() {
  const d = await getDb();
  try {
    await d.execute("UPDATE sync_changes SET synced = 1 WHERE synced = 0");
  } catch {
    // Table doesn't exist yet
  }
}

/**
 * Push local changes to server
 * @param {string} serverUrl
 * @returns {Promise<boolean>}
 */
async function pushChanges(serverUrl) {
  const changes = await getUnsyncedChanges();
  if (changes.length === 0) return true;

  try {
    const res = await fetch(`${serverUrl}/api/sync/push`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ changes, client_id: CLIENT_ID }),
    });

    if (res.ok) {
      await markSynced();
      return true;
    }
    return false;
  } catch {
    return false; // Server unreachable — that's fine, we're local-first
  }
}

/**
 * Pull server changes and apply to local SQLite
 * @param {string} serverUrl
 * @returns {Promise<boolean>}
 */
async function pullChanges(serverUrl) {
  const since = getLastSync() || "1970-01-01T00:00:00Z";

  try {
    const res = await fetch(
      `${serverUrl}/api/sync/pull?since=${encodeURIComponent(since)}&client_id=${CLIENT_ID}`
    );
    if (!res.ok) return false;

    /** @type {{changes: SyncChange[], server_time: string}} */
    const data = await res.json();
    const d = await getDb();

    for (const change of data.changes) {
      await applyServerChange(d, change);
    }

    setLastSync(data.server_time);
    return true;
  } catch {
    return false;
  }
}

/**
 * Apply a single server change to local SQLite
 * @param {import('@tauri-apps/plugin-sql').default} d
 * @param {SyncChange} change
 */
async function applyServerChange(d, change) {
  const { entity_table, action, payload } = change;

  if (entity_table === "moves") {
    if (action === "create" || action === "update") {
      await d.execute(
        `INSERT OR REPLACE INTO moves (id, name, category, video_url, notes, created_at)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [payload.id, payload.name, payload.category, payload.video_url, payload.notes, payload.created_at]
      );
    } else if (action === "delete") {
      await d.execute("DELETE FROM moves WHERE id = $1", [change.entity_id]);
    }
  }

  if (entity_table === "fsrs_cards") {
    if (action === "create" || action === "update") {
      await d.execute(
        `INSERT OR REPLACE INTO fsrs_cards (entity_id, due, stability, difficulty, elapsed_days, scheduled_days, reps, lapses, state, last_review)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)`,
        [
          payload.entity_id, payload.due, payload.stability, payload.difficulty,
          payload.elapsed_days, payload.scheduled_days, payload.reps, payload.lapses,
          payload.state, payload.last_review,
        ]
      );
    }
  }

  if (entity_table === "reviews") {
    if (action === "create") {
      await d.execute(
        `INSERT OR IGNORE INTO reviews (id, move_id, rating, reviewed_at)
         VALUES ($1, $2, $3, $4)`,
        [payload.id, payload.move_id, payload.rating, payload.reviewed_at]
      );
    }
  }
}

/**
 * Full sync: push then pull
 * @param {SyncConfig} config
 * @returns {Promise<{pushed: boolean, pulled: boolean}>}
 */
export async function sync(config) {
  const pushed = await pushChanges(config.serverUrl);
  const pulled = await pullChanges(config.serverUrl);
  return { pushed, pulled };
}

/**
 * Export all local data as JSON
 * @returns {Promise<string>}
 */
export async function exportDataAsJson() {
  const d = await getDb();

  const moves = await d.select("SELECT * FROM moves");
  const cards = await d.select("SELECT * FROM fsrs_cards");
  const reviews = await d.select("SELECT * FROM reviews");

  return JSON.stringify(
    { exported_at: new Date().toISOString(), moves, fsrs_cards: cards, reviews },
    null,
    2
  );
}

/**
 * Export reviews as CSV
 * @returns {Promise<string>}
 */
export async function exportReviewsAsCsv() {
  const d = await getDb();
  /** @type {Array<{id: string, move_id: string, rating: number, reviewed_at: string}>} */
  const reviews = await d.select(
    `SELECT r.id, r.move_id, m.name as move_name, r.rating, r.reviewed_at
     FROM reviews r LEFT JOIN moves m ON r.move_id = m.id
     ORDER BY r.reviewed_at DESC`
  );

  const header = "id,move_id,move_name,rating,reviewed_at";
  const rows = reviews.map(
    (r) => `${r.id},${r.move_id},"${r.move_name ?? ""}",${r.rating},${r.reviewed_at}`
  );
  return [header, ...rows].join("\n");
}
