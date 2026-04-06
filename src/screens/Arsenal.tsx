import { useEffect, useState, useCallback } from "react";
import { getAllMoves, createMove, deleteMove, type Move } from "../db";

const CATEGORIES = ["footwork", "freeze", "power", "toprock", "combo", "other"];

export default function Arsenal() {
  const [moves, setMoves] = useState<Move[]>([]);
  const [showAdd, setShowAdd] = useState(false);
  const [name, setName] = useState("");
  const [category, setCategory] = useState("footwork");
  const [videoUrl, setVideoUrl] = useState("");
  const [filter, setFilter] = useState("all");

  const load = useCallback(async () => {
    setMoves(await getAllMoves());
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const handleAdd = async () => {
    if (!name.trim()) return;
    await createMove(name.trim(), category, videoUrl || undefined);
    setName("");
    setVideoUrl("");
    setShowAdd(false);
    await load();
  };

  const handleDelete = async (id: string) => {
    await deleteMove(id);
    await load();
  };

  const filtered =
    filter === "all" ? moves : moves.filter((m) => m.category === filter);

  return (
    <div className="screen">
      <div className="screen-header">
        <h1>Arsenal</h1>
        <span className="badge">{moves.length} moves</span>
      </div>

      <div className="filter-row">
        <button
          className={`chip ${filter === "all" ? "active" : ""}`}
          onClick={() => setFilter("all")}
        >
          All
        </button>
        {CATEGORIES.map((c) => (
          <button
            key={c}
            className={`chip ${filter === c ? "active" : ""}`}
            onClick={() => setFilter(c)}
          >
            {c}
          </button>
        ))}
      </div>

      {showAdd && (
        <div className="card add-form">
          <input
            autoFocus
            placeholder="Move name"
            value={name}
            onChange={(e) => setName(e.target.value)}
            onKeyDown={(e) => e.key === "Enter" && handleAdd()}
          />
          <select value={category} onChange={(e) => setCategory(e.target.value)}>
            {CATEGORIES.map((c) => (
              <option key={c} value={c}>
                {c}
              </option>
            ))}
          </select>
          <input
            placeholder="Video URL (optional)"
            value={videoUrl}
            onChange={(e) => setVideoUrl(e.target.value)}
          />
          <div className="btn-row">
            <button className="btn primary" onClick={handleAdd}>
              Add Move
            </button>
            <button className="btn" onClick={() => setShowAdd(false)}>
              Cancel
            </button>
          </div>
        </div>
      )}

      <div className="move-list">
        {filtered.map((m) => (
          <div key={m.id} className="card move-card">
            <div className="move-info">
              <span className="move-name">{m.name}</span>
              <span className={`category-tag ${m.category}`}>{m.category}</span>
            </div>
            {m.video_url && (
              <video src={m.video_url} className="move-thumb" muted />
            )}
            <button
              className="btn-icon danger"
              onClick={() => handleDelete(m.id)}
              title="Delete"
            >
              &times;
            </button>
          </div>
        ))}
        {filtered.length === 0 && (
          <div className="empty">
            {moves.length === 0
              ? "No moves yet. Add your first move!"
              : "No moves in this category."}
          </div>
        )}
      </div>

      {!showAdd && (
        <button className="fab" onClick={() => setShowAdd(true)}>
          +
        </button>
      )}
    </div>
  );
}
