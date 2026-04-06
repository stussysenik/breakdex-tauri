import { useState } from "react";
import Arsenal from "./screens/Arsenal";
import Drill from "./screens/Drill";
import Stats from "./screens/Stats";

type Tab = "arsenal" | "drill" | "stats";

export default function App() {
  const [tab, setTab] = useState<Tab>("arsenal");

  return (
    <div className="app">
      <main className="app-content">
        {tab === "arsenal" && <Arsenal />}
        {tab === "drill" && <Drill />}
        {tab === "stats" && <Stats />}
      </main>

      <nav className="tab-bar">
        <button
          className={`tab ${tab === "arsenal" ? "active" : ""}`}
          onClick={() => setTab("arsenal")}
        >
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M4 6h16M4 12h16M4 18h16" />
          </svg>
          <span>Arsenal</span>
        </button>
        <button
          className={`tab ${tab === "drill" ? "active" : ""}`}
          onClick={() => setTab("drill")}
        >
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <rect x="3" y="3" width="18" height="18" rx="2" />
            <path d="M12 8v8M8 12h8" />
          </svg>
          <span>Drill</span>
        </button>
        <button
          className={`tab ${tab === "stats" ? "active" : ""}`}
          onClick={() => setTab("stats")}
        >
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M18 20V10M12 20V4M6 20v-6" />
          </svg>
          <span>Progress</span>
        </button>
      </nav>
    </div>
  );
}
