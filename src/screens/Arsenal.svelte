<script>
  import { getAllMoves, createMove, deleteMove } from "../db.js";

  const CATEGORIES = ["footwork", "freeze", "power", "toprock", "combo", "other"];

  /** @type {import('../db.js').Move[]} */
  let moves = $state([]);
  let filter = $state("all");
  let showAdd = $state(false);
  let name = $state("");
  let category = $state("footwork");
  let videoUrl = $state("");

  const filtered = $derived(
    filter === "all" ? moves : moves.filter((m) => m.category === filter)
  );

  async function load() {
    moves = await getAllMoves();
  }

  async function handleAdd() {
    if (!name.trim()) return;
    await createMove(name.trim(), category, videoUrl || undefined);
    name = "";
    videoUrl = "";
    showAdd = false;
    await load();
  }

  /**
   * @param {string} id
   */
  async function handleDelete(id) {
    await deleteMove(id);
    await load();
  }

  /** @param {KeyboardEvent} e */
  function onKeydown(e) {
    if (e.key === "Enter") handleAdd();
  }

  load();
</script>

<div class="screen">
  <div class="screen-header">
    <h1>Arsenal</h1>
    <span class="badge">{moves.length} moves</span>
  </div>

  <div class="filter-row">
    <button class="chip" class:active={filter === "all"} onclick={() => filter = "all"}>
      All
    </button>
    {#each CATEGORIES as cat}
      <button class="chip" class:active={filter === cat} onclick={() => filter = cat}>
        {cat}
      </button>
    {/each}
  </div>

  {#if showAdd}
    <div class="card add-form">
      <input
        autofocus
        placeholder="Move name"
        bind:value={name}
        onkeydown={onKeydown}
      />
      <select bind:value={category}>
        {#each CATEGORIES as c}
          <option value={c}>{c}</option>
        {/each}
      </select>
      <input placeholder="Video URL (optional)" bind:value={videoUrl} />
      <div class="btn-row">
        <button class="btn primary" onclick={handleAdd}>Add Move</button>
        <button class="btn" onclick={() => showAdd = false}>Cancel</button>
      </div>
    </div>
  {/if}

  <div class="move-list">
    {#each filtered as m (m.id)}
      <div class="card move-card">
        <div class="move-info">
          <div class="move-top-row">
            <span class="move-name">{m.name}</span>
            <span class="category-tag {m.category}">{m.category}</span>
          </div>
          {#if m.video_url}
            <a class="video-link" href={m.video_url} target="_blank" rel="noopener">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polygon points="5 3 19 12 5 21 5 3"/></svg>
              Video
            </a>
          {/if}
        </div>
        <button class="btn-icon danger" title="Delete" onclick={() => handleDelete(m.id)}>
          &times;
        </button>
      </div>
    {:else}
      <div class="empty">
        {moves.length === 0 ? "No moves yet. Add your first move!" : "No moves in this category."}
      </div>
    {/each}
  </div>

  {#if !showAdd}
    <button class="fab" onclick={() => showAdd = true}>+</button>
  {/if}
</div>
