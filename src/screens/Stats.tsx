import { useEffect, useState, useCallback } from "react";
import { getReviewStats } from "../db";
import { STATE_LABELS } from "../fsrs";

interface StatsData {
  totalReviews: number;
  todayReviews: number;
  cardsByState: { state: number; count: number }[];
  categoryMastery: { category: string; total: number; mastered: number }[];
}

export default function Stats() {
  const [stats, setStats] = useState<StatsData | null>(null);

  const load = useCallback(async () => {
    setStats(await getReviewStats());
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  if (!stats) {
    return (
      <div className="screen center">
        <div className="spinner" />
      </div>
    );
  }

  const totalCards = stats.cardsByState.reduce((s, c) => s + c.count, 0);

  return (
    <div className="screen">
      <div className="screen-header">
        <h1>Progress</h1>
      </div>

      <div className="stats-grid">
        <div className="stat-card">
          <div className="stat-value">{totalCards}</div>
          <div className="stat-label">Total Moves</div>
        </div>
        <div className="stat-card">
          <div className="stat-value">{stats.totalReviews}</div>
          <div className="stat-label">All Reviews</div>
        </div>
        <div className="stat-card highlight">
          <div className="stat-value">{stats.todayReviews}</div>
          <div className="stat-label">Today</div>
        </div>
      </div>

      <h3>Cards by State</h3>
      <div className="state-bars">
        {[0, 1, 2, 3].map((state) => {
          const count =
            stats.cardsByState.find((c) => c.state === state)?.count ?? 0;
          const pct = totalCards > 0 ? (count / totalCards) * 100 : 0;
          return (
            <div key={state} className="state-bar-row">
              <span className="state-label">{STATE_LABELS[state]}</span>
              <div className="state-bar">
                <div
                  className={`state-bar-fill state-${state}`}
                  style={{ width: `${pct}%` }}
                />
              </div>
              <span className="state-count">{count}</span>
            </div>
          );
        })}
      </div>

      <h3>Category Mastery</h3>
      <div className="mastery-list">
        {stats.categoryMastery.map((cm) => {
          const pct =
            cm.total > 0 ? Math.round((cm.mastered / cm.total) * 100) : 0;
          return (
            <div key={cm.category} className="mastery-row">
              <span className={`category-tag ${cm.category}`}>
                {cm.category}
              </span>
              <div className="mastery-bar">
                <div
                  className="mastery-bar-fill"
                  style={{ width: `${pct}%` }}
                />
              </div>
              <span className="mastery-pct">{pct}%</span>
            </div>
          );
        })}
        {stats.categoryMastery.length === 0 && (
          <div className="empty">Add moves to see mastery progress.</div>
        )}
      </div>
    </div>
  );
}
