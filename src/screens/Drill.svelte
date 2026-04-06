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

  /**
   * Detect if a URL is a YouTube or Vimeo link and return embed URL.
   * Returns null for non-embeddable URLs.
   * @param {string | null} url
   * @returns {{ type: "embed", src: string } | { type: "video", src: string } | { type: "link", src: string } | null}
   */
  function videoInfo(url) {
    if (!url) return null;
    // YouTube
    const yt = url.match(/(?:youtube\.com\/watch\?v=|youtu\.be\/|youtube\.com\/embed\/)([a-zA-Z0-9_-]{11})/);
    if (yt) return { type: "embed", src: `https://www.youtube.com/embed/${yt[1]}` };
    // Vimeo
    const vm = url.match(/vimeo\.com\/(\d+)/);
    if (vm) return { type: "embed", src: `https://player.vimeo.com/video/${vm[1]}` };
    // Direct video file
    if (/\.(mp4|webm|mov|m4v)(\?|$)/i.test(url)) return { type: "video", src: url };
    // Fallback: treat as link
    return { type: "link", src: url };
  }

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
          {#if current.video_url}
            {@const vi = videoInfo(current.video_url)}
            {#if vi?.type === "embed"}
              <iframe class="flashcard-embed" src={vi.src} title="Move video" frameborder="0" allow="autoplay; encrypted-media" allowfullscreen></iframe>
            {:else if vi?.type === "video"}
              <!-- svelte-ignore a11y_media_has_caption -->
              <video class="flashcard-video" src={vi.src} controls playsinline></video>
            {:else if vi}
              <a class="video-link" href={vi.src} target="_blank" rel="noopener">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polygon points="5 3 19 12 5 21 5 3"/></svg>
                Watch video
              </a>
            {/if}
          {/if}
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
