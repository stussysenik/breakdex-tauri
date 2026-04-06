<script>
  import { getDueCards } from "../db.js";
  import { reviewCard, STATE_LABELS } from "../fsrs.js";

  /** @type {import('../db.js').DueCard[]} */
  let cards = $state([]);
  let index = $state(0);
  let revealed = $state(false);
  let reviewed = $state(0);
  let loading = $state(true);

  const sessionDone = $derived(cards.length === 0 || index >= cards.length);
  const current = $derived(cards[index]);

  async function load() {
    loading = true;
    cards = await getDueCards();
    index = 0;
    revealed = false;
    reviewed = 0;
    loading = false;
  }

  /** @param {import('../fsrs.js').RatingName} rating */
  async function handleRate(rating) {
    if (!current) return;
    await reviewCard(current, rating);
    reviewed++;
    index++;
    revealed = false;
  }

  /** @type {import('../fsrs.js').RatingName[]} */
  const ratings = ["again", "hard", "good", "easy"];

  load();
</script>

{#if loading}
  <div class="screen center">
    <div class="spinner"></div>
  </div>
{:else if sessionDone}
  <div class="screen center">
    <div class="completion-card">
      <div class="completion-icon">&#10003;</div>
      <h2>{reviewed > 0 ? "Session Complete!" : "All Caught Up"}</h2>
      <p>
        {reviewed > 0
          ? `You reviewed ${reviewed} move${reviewed !== 1 ? "s" : ""}.`
          : "No moves are due for review right now."}
      </p>
      <button class="btn primary" onclick={load}>
        {reviewed > 0 ? "Review Again" : "Refresh"}
      </button>
    </div>
  </div>
{:else}
  <div class="screen">
    <div class="screen-header">
      <h1>Drill</h1>
      <span class="badge">{index + 1} / {cards.length}</span>
    </div>

    <div class="drill-progress">
      <div class="drill-progress-bar" style="width: {((index + 1) / cards.length) * 100}%"></div>
    </div>

    {#if current}
      <div
        class="flashcard"
        onclick={() => !revealed && (revealed = true)}
        role="button"
        tabindex="0"
        onkeydown={(e) => e.key === "Enter" && !revealed && (revealed = true)}
      >
        <div class="category-tag {current.category}">{current.category}</div>
        <div class="flashcard-state">{STATE_LABELS[current.state]}</div>

        {#if revealed}
          <h2 class="flashcard-name">{current.name}</h2>
          {#if current.notes}
            <p class="flashcard-notes">{current.notes}</p>
          {/if}
        {:else}
          <h2 class="flashcard-name">Tap to reveal</h2>
          <p class="flashcard-hint">Visualize the move, then tap</p>
        {/if}
      </div>
    {/if}

    {#if revealed}
      <div class="rating-row">
        {#each ratings as r}
          <button class="btn rating-btn {r}" onclick={() => handleRate(r)}>
            {r}
          </button>
        {/each}
      </div>
    {/if}
  </div>
{/if}
