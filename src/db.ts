import Database from "@tauri-apps/plugin-sql";

let db: Database | null = null;

export async function getDb(): Promise<Database> {
  if (!db) {
    db = await Database.load("sqlite:breakdex.db");
  }
  return db;
}

export function uuid(): string {
  return crypto.randomUUID();
}

// --- Move CRUD ---

export interface Move {
  id: string;
  name: string;
  category: string;
  video_url: string | null;
  notes: string | null;
  created_at: string;
}

export async function getAllMoves(): Promise<Move[]> {
  const d = await getDb();
  return d.select("SELECT * FROM moves ORDER BY created_at DESC");
}

export async function createMove(
  name: string,
  category: string,
  videoUrl?: string,
  notes?: string
): Promise<string> {
  const d = await getDb();
  const id = uuid();
  await d.execute(
    "INSERT INTO moves (id, name, category, video_url, notes) VALUES ($1, $2, $3, $4, $5)",
    [id, name, category, videoUrl ?? null, notes ?? null]
  );
  // Also create an FSRS card for this move
  await d.execute(
    "INSERT INTO fsrs_cards (entity_id) VALUES ($1)",
    [id]
  );
  return id;
}

export async function deleteMove(id: string): Promise<void> {
  const d = await getDb();
  await d.execute("DELETE FROM fsrs_cards WHERE entity_id = $1", [id]);
  await d.execute("DELETE FROM reviews WHERE move_id = $1", [id]);
  await d.execute("DELETE FROM moves WHERE id = $1", [id]);
}

// --- FSRS Card ---

export interface FsrsCard {
  entity_id: string;
  due: string;
  stability: number;
  difficulty: number;
  elapsed_days: number;
  scheduled_days: number;
  reps: number;
  lapses: number;
  state: number;
  last_review: string | null;
}

export async function getCard(entityId: string): Promise<FsrsCard | null> {
  const d = await getDb();
  const rows: FsrsCard[] = await d.select(
    "SELECT * FROM fsrs_cards WHERE entity_id = $1",
    [entityId]
  );
  return rows[0] ?? null;
}

export async function updateCard(card: FsrsCard): Promise<void> {
  const d = await getDb();
  await d.execute(
    `UPDATE fsrs_cards SET due=$1, stability=$2, difficulty=$3, elapsed_days=$4,
     scheduled_days=$5, reps=$6, lapses=$7, state=$8, last_review=$9
     WHERE entity_id=$10`,
    [
      card.due,
      card.stability,
      card.difficulty,
      card.elapsed_days,
      card.scheduled_days,
      card.reps,
      card.lapses,
      card.state,
      card.last_review,
      card.entity_id,
    ]
  );
}

export async function getDueCards(): Promise<(Move & FsrsCard)[]> {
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

export interface Review {
  id: string;
  move_id: string;
  rating: number;
  reviewed_at: string;
}

export async function recordReview(
  moveId: string,
  rating: number
): Promise<void> {
  const d = await getDb();
  await d.execute(
    "INSERT INTO reviews (id, move_id, rating) VALUES ($1, $2, $3)",
    [uuid(), moveId, rating]
  );
}

export async function getReviewStats(): Promise<{
  totalReviews: number;
  todayReviews: number;
  cardsByState: { state: number; count: number }[];
  categoryMastery: { category: string; total: number; mastered: number }[];
}> {
  const d = await getDb();

  const total: { count: number }[] = await d.select(
    "SELECT COUNT(*) as count FROM reviews"
  );
  const today: { count: number }[] = await d.select(
    "SELECT COUNT(*) as count FROM reviews WHERE date(reviewed_at) = date('now')"
  );
  const byState: { state: number; count: number }[] = await d.select(
    "SELECT state, COUNT(*) as count FROM fsrs_cards GROUP BY state"
  );
  const mastery: { category: string; total: number; mastered: number }[] =
    await d.select(
      `SELECT m.category, COUNT(*) as total,
              SUM(CASE WHEN c.state = 2 THEN 1 ELSE 0 END) as mastered
       FROM moves m
       JOIN fsrs_cards c ON m.id = c.entity_id
       GROUP BY m.category`
    );

  return {
    totalReviews: total[0]?.count ?? 0,
    todayReviews: today[0]?.count ?? 0,
    cardsByState: byState,
    categoryMastery: mastery,
  };
}
