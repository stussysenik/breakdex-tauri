<script>
  import Arsenal from "./screens/Arsenal.svelte";
  import Drill from "./screens/Drill.svelte";
  import Stats from "./screens/Stats.svelte";

  /** @type {"arsenal" | "drill" | "stats"} */
  let tab = $state("arsenal");

  const tabs = [
    { id: "arsenal", label: "Arsenal", icon: '<path d="M4 6h16M4 12h16M4 18h16"/>' },
    { id: "drill", label: "Drill", icon: '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M12 8v8M8 12h8"/>' },
    { id: "stats", label: "Progress", icon: '<path d="M18 20V10M12 20V4M6 20v-6"/>' },
  ];
</script>

<div class="app">
  <main class="app-content">
    {#if tab === "arsenal"}
      <Arsenal />
    {:else if tab === "drill"}
      <Drill />
    {:else}
      <Stats />
    {/if}
  </main>

  <nav class="tab-bar">
    {#each tabs as t}
      <button
        class="tab"
        class:active={tab === t.id}
        onclick={() => tab = /** @type {typeof tab} */ (t.id)}
      >
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          {@html t.icon}
        </svg>
        <span>{t.label}</span>
      </button>
    {/each}
  </nav>
</div>
