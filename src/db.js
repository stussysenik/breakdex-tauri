// @ts-check
import Database from "@tauri-apps/plugin-sql";
import { trackChange } from "./sync.js";

/** @type {Database | null} */
let db = null;

/**
 * Get the singleton database connection
 * @returns {Promise<Database>}
 */
export async function getDb() {
  if (!db) {
    db = await Database.load("sqlite:breakdex.db");
  }
  return db;
}

/** @returns {string} */
export function uuid() {
  return crypto.randomUUID();
}

// --- Types ---

/**
 * @typedef {Object} Move
 * @property {string} id
 * @property {string} name
 * @property {string} category
 * @property {string | null} video_url
 * @property {string | null} notes
 * @property {string} created_at
 */

/**
 * @typedef {Object} FsrsCard
 * @property {string} entity_id
 * @property {string} due
 * @property {number} stability
 * @property {number} difficulty
 * @property {number} elapsed_days
 * @property {number} scheduled_days
 * @property {number} reps
 * @property {number} lapses
 * @property {number} state
 * @property {string | null} last_review
 */

/**
 * @typedef {Move & FsrsCard} DueCard
 */

/**
 * @typedef {Object} ReviewStats
 * @property {number} totalReviews
 * @property {number} todayReviews
 * @property {Array<{state: number, count: number}>} cardsByState
 * @property {Array<{category: string, total: number, mastered: number}>} categoryMastery
 */

// --- Move CRUD ---

/** @returns {Promise<Move[]>} */
export async function getAllMoves() {
  const d = await getDb();
  return d.select("SELECT * FROM moves ORDER BY created_at DESC");
}

/**
 * @param {string} name
 * @param {string} category
 * @param {string} [videoUrl]
 * @param {string} [notes]
 * @returns {Promise<string>}
 */
export async function createMove(name, category, videoUrl, notes) {
  const d = await getDb();
  const id = uuid();
  await d.execute(
    "INSERT INTO moves (id, name, category, video_url, notes) VALUES ($1, $2, $3, $4, $5)",
    [id, name, category, videoUrl ?? null, notes ?? null]
  );
  await d.execute("INSERT INTO fsrs_cards (entity_id) VALUES ($1)", [id]);
  trackChange(id, "moves", "create", { id, name, category, video_url: videoUrl ?? null, notes: notes ?? null });
  return id;
}

/** @param {string} id */
export async function deleteMove(id) {
  const d = await getDb();
  await d.execute("DELETE FROM fsrs_cards WHERE entity_id = $1", [id]);
  await d.execute("DELETE FROM reviews WHERE move_id = $1", [id]);
  await d.execute("DELETE FROM moves WHERE id = $1", [id]);
  trackChange(id, "moves", "delete", { id });
}

// --- FSRS Card ---

/**
 * @param {string} entityId
 * @returns {Promise<FsrsCard | null>}
 */
export async function getCard(entityId) {
  const d = await getDb();
  /** @type {FsrsCard[]} */
  const rows = await d.select(
    "SELECT * FROM fsrs_cards WHERE entity_id = $1",
    [entityId]
  );
  return rows[0] ?? null;
}

/** @param {FsrsCard} card */
export async function updateCard(card) {
  const d = await getDb();
  await d.execute(
    `UPDATE fsrs_cards SET due=$1, stability=$2, difficulty=$3, elapsed_days=$4,
     scheduled_days=$5, reps=$6, lapses=$7, state=$8, last_review=$9
     WHERE entity_id=$10`,
    [
      card.due, card.stability, card.difficulty, card.elapsed_days,
      card.scheduled_days, card.reps, card.lapses, card.state,
      card.last_review, card.entity_id,
    ]
  );
  trackChange(card.entity_id, "fsrs_cards", "update", card);
}

/** @returns {Promise<DueCard[]>} */
export async function getDueCards() {
  const d = await getDb();
  return d.select(
    `SELECT m.*, c.due, c.stability, c.difficulty, c.elapsed_days,
            c.scheduled_days, c.reps, c.lapses, c.state, c.last_review
     FROM moves m
     JOIN fsrs_cards c ON m.id = c.entity_id
     WHERE c.due <= datetime('now')
     ORDER BY c.due ASC`
  );
}

// --- Reviews ---

/**
 * @param {string} moveId
 * @param {number} rating
 */
export async function recordReview(moveId, rating) {
  const d = await getDb();
  const reviewId = uuid();
  const reviewedAt = new Date().toISOString();
  await d.execute(
    "INSERT INTO reviews (id, move_id, rating, reviewed_at) VALUES ($1, $2, $3, $4)",
    [reviewId, moveId, rating, reviewedAt]
  );
  trackChange(reviewId, "reviews", "create", { id: reviewId, move_id: moveId, rating, reviewed_at: reviewedAt });
}

/** @returns {Promise<ReviewStats>} */
export async function getReviewStats() {
  const d = await getDb();
  /** @type {{count: number}[]} */
  const total = await d.select("SELECT COUNT(*) as count FROM reviews");
  /** @type {{count: number}[]} */
  const today = await d.select(
    "SELECT COUNT(*) as count FROM reviews WHERE date(reviewed_at) = date('now')"
  );
  const byState = await d.select(
    "SELECT state, COUNT(*) as count FROM fsrs_cards GROUP BY state"
  );
  const mastery = await d.select(
    `SELECT m.category, COUNT(*) as total,
            SUM(CASE WHEN c.state = 2 THEN 1 ELSE 0 END) as mastered
     FROM moves m JOIN fsrs_cards c ON m.id = c.entity_id
     GROUP BY m.category`
  );
  return {
    totalReviews: total[0]?.count ?? 0,
    todayReviews: today[0]?.count ?? 0,
    cardsByState: byState,
    categoryMastery: mastery,
  };
}
