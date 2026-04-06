// @ts-check
import { createEmptyCard, fsrs, generatorParameters, Rating } from "ts-fsrs";
import { updateCard, recordReview } from "./db.js";

const params = generatorParameters({ request_retention: 0.85 });
const scheduler = fsrs(params);

/** FSRS state labels */
export const STATE_LABELS = /** @type {const} */ (["New", "Learning", "Review", "Relearning"]);

/** @typedef {"again" | "hard" | "good" | "easy"} RatingName */

/** @type {Record<RatingName, number>} */
const ratingMap = {
  again: Rating.Again,
  hard: Rating.Hard,
  good: Rating.Good,
  easy: Rating.Easy,
};

/**
 * Convert DB card to ts-fsrs Card format
 * @param {import('./db.js').FsrsCard} dbCard
 * @returns {import('ts-fsrs').Card}
 */
function toFsrsCard(dbCard) {
  if (dbCard.reps === 0 && dbCard.state === 0) {
    return createEmptyCard(new Date(dbCard.due));
  }
  return /** @type {import('ts-fsrs').Card} */ ({
    due: new Date(dbCard.due),
    stability: dbCard.stability,
    difficulty: dbCard.difficulty,
    elapsed_days: dbCard.elapsed_days,
    scheduled_days: dbCard.scheduled_days,
    reps: dbCard.reps,
    lapses: dbCard.lapses,
    state: dbCard.state,
    last_review: dbCard.last_review ? new Date(dbCard.last_review) : undefined,
  });
}

/**
 * Convert ts-fsrs Card back to DB format
 * @param {string} entityId
 * @param {import('ts-fsrs').Card} card
 * @returns {import('./db.js').FsrsCard}
 */
function toDbCard(entityId, card) {
  return {
    entity_id: entityId,
    due: card.due.toISOString(),
    stability: card.stability,
    difficulty: card.difficulty,
    elapsed_days: card.elapsed_days,
    scheduled_days: card.scheduled_days,
    reps: card.reps,
    lapses: card.lapses,
    state: card.state,
    last_review: card.last_review
      ? new Date(card.last_review).toISOString()
      : null,
  };
}

/**
 * Review a card and persist the result
 * @param {import('./db.js').FsrsCard} dbCard
 * @param {RatingName} ratingName
 * @returns {Promise<import('./db.js').FsrsCard>}
 */
export async function reviewCard(dbCard, ratingName) {
  const fsrsCard = toFsrsCard(dbCard);
  const rating = ratingMap[ratingName];
  const now = new Date();

  const scheduling = scheduler.repeat(fsrsCard, now);
  const result = scheduling[/** @type {any} */ (rating)];
  const updated = toDbCard(dbCard.entity_id, result.card);

  await updateCard(updated);
  await recordReview(dbCard.entity_id, rating);

  return updated;
}
