import {
  createEmptyCard,
  fsrs,
  generatorParameters,
  Rating,
  type Card,
} from "ts-fsrs";
import { type FsrsCard, updateCard, recordReview } from "./db";

const params = generatorParameters({ request_retention: 0.85 });
const scheduler = fsrs(params);

function toFsrsCard(dbCard: FsrsCard): Card {
  if (dbCard.reps === 0 && dbCard.state === 0) {
    return createEmptyCard(new Date(dbCard.due));
  }
  return {
    due: new Date(dbCard.due),
    stability: dbCard.stability,
    difficulty: dbCard.difficulty,
    elapsed_days: dbCard.elapsed_days,
    scheduled_days: dbCard.scheduled_days,
    reps: dbCard.reps,
    lapses: dbCard.lapses,
    state: dbCard.state,
    last_review: dbCard.last_review ? new Date(dbCard.last_review) : undefined,
  } as Card;
}

function toDbCard(entityId: string, card: Card): FsrsCard {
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

export type RatingName = "again" | "hard" | "good" | "easy";

const ratingMap: Record<RatingName, Rating> = {
  again: Rating.Again,
  hard: Rating.Hard,
  good: Rating.Good,
  easy: Rating.Easy,
};

export async function reviewCard(
  dbCard: FsrsCard,
  ratingName: RatingName
): Promise<FsrsCard> {
  const fsrsCard = toFsrsCard(dbCard);
  const rating = ratingMap[ratingName];
  const now = new Date();

  const scheduling = scheduler.repeat(fsrsCard, now);
  const result = scheduling[rating as unknown as keyof typeof scheduling] as { card: Card };
  const updated = toDbCard(dbCard.entity_id, result.card);

  await updateCard(updated);
  await recordReview(dbCard.entity_id, rating);

  return updated;
}

/** FSRS state labels */
export const STATE_LABELS = ["New", "Learning", "Review", "Relearning"] as const;
