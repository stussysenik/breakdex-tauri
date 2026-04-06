<script>
  import { getReviewStats } from "../db.js";
  import { STATE_LABELS } from "../fsrs.js";

  /** @type {import('../db.js').ReviewStats | null} */
  let stats = $state(null);

  const totalCards = $derived(
    stats ? stats.cardsByState.reduce((s, c) => s + c.count, 0) : 0
  );

  async function load() {
    stats = await getReviewStats();
  }

  load();
</script>

{#if !stats}
  <div class="screen center">
    <div class="spinner"></div>
  </div>
{:else}
  <div class="screen">
    <div class="screen-header">
      <h1>Progress</h1>
    </div>

    <div class="stats-grid">
      <div class="stat-card">
        <div class="stat-value">{totalCards}</div>
        <div class="stat-label">Moves</div>
      </div>
      <div class="stat-card">
        <div class="stat-value">{stats.totalReviews}</div>
        <div class="stat-label">Reviews</div>
      </div>
      <div class="stat-card highlight">
        <div class="stat-value">{stats.todayReviews}</div>
        <div class="stat-label">Today</div>
      </div>
    </div>

    <h3>Cards by State</h3>
    <div class="state-bars">
      {#each [0, 1, 2, 3] as state}
        {@const count = stats.cardsByState.find((c) => c.state === state)?.count ?? 0}
        {@const pct = totalCards > 0 ? (count / totalCards) * 100 : 0}
        <div class="state-bar-row">
          <span class="state-label">{STATE_LABELS[state]}</span>
          <div class="state-bar">
            <div class="state-bar-fill state-{state}" style="width: {pct}%"></div>
          </div>
          <span class="state-count">{count}</span>
        </div>
      {/each}
    </div>

    <h3>Category Mastery</h3>
    <div class="mastery-list">
      {#each stats.categoryMastery as cm}
        {@const pct = cm.total > 0 ? Math.round((cm.mastered / cm.total) * 100) : 0}
        <div class="mastery-row">
          <span class="category-tag {cm.category}">{cm.category}</span>
          <div class="mastery-bar">
            <div class="mastery-bar-fill" style="width: {pct}%"></div>
          </div>
          <span class="mastery-pct">{pct}%</span>
        </div>
      {:else}
        <div class="empty">Add moves to see mastery progress.</div>
      {/each}
    </div>
  </div>
{/if}
