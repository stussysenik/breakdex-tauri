import { useEffect, useState, useCallback } from "react";
import { getDueCards, type Move, type FsrsCard } from "../db";
import { reviewCard, STATE_LABELS, type RatingName } from "../fsrs";

type DueCard = Move & FsrsCard;

export default function Drill() {
  const [cards, setCards] = useState<DueCard[]>([]);
  const [index, setIndex] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [sessionDone, setSessionDone] = useState(false);
  const [reviewed, setReviewed] = useState(0);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setLoading(true);
    const due = await getDueCards();
    setCards(due);
    setIndex(0);
    setRevealed(false);
    setSessionDone(due.length === 0);
    setReviewed(0);
    setLoading(false);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const current = cards[index];

  const handleRate = async (rating: RatingName) => {
    if (!current) return;
    await reviewCard(current, rating);
    setReviewed((r) => r + 1);

    if (index + 1 >= cards.length) {
      setSessionDone(true);
    } else {
      setIndex((i) => i + 1);
      setRevealed(false);
    }
  };

  if (loading) {
    return (
      <div className="screen center">
        <div className="spinner" />
      </div>
    );
  }

  if (sessionDone) {
    return (
      <div className="screen center">
        <div className="completion-card">
          <div className="completion-icon">&#10003;</div>
          <h2>{reviewed > 0 ? "Session Complete!" : "All Caught Up"}</h2>
          <p>
            {reviewed > 0
              ? `You reviewed ${reviewed} move${reviewed !== 1 ? "s" : ""}.`
              : "No moves are due for review right now."}
          </p>
          <button className="btn primary" onClick={load}>
            {reviewed > 0 ? "Review Again" : "Refresh"}
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="screen">
      <div className="screen-header">
        <h1>Drill</h1>
        <span className="badge">
          {index + 1} / {cards.length}
        </span>
      </div>

      <div className="drill-progress">
        <div
          className="drill-progress-bar"
          style={{ width: `${((index + 1) / cards.length) * 100}%` }}
        />
      </div>

      {current && (
        <div className="flashcard" onClick={() => !revealed && setRevealed(true)}>
          <div className={`category-tag ${current.category}`}>
            {current.category}
          </div>
          <div className="flashcard-state">
            {STATE_LABELS[current.state]}
          </div>

          {current.video_url && revealed && (
            <video
              src={current.video_url}
              className="flashcard-video"
              controls
              autoPlay
              loop
              muted
            />
          )}

          <h2 className="flashcard-name">
            {revealed ? current.name : "Tap to reveal"}
          </h2>

          {current.notes && revealed && (
            <p className="flashcard-notes">{current.notes}</p>
          )}

          {!revealed && (
            <p className="flashcard-hint">Visualize the move, then tap</p>
          )}
        </div>
      )}

      {revealed && (
        <div className="rating-row">
          {(["again", "hard", "good", "easy"] as RatingName[]).map((r) => (
            <button
              key={r}
              className={`btn rating-btn ${r}`}
              onClick={() => handleRate(r)}
            >
              {r}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
