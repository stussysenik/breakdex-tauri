<script>
  import Arsenal from "./screens/Arsenal.svelte";
  import Drill from "./screens/Drill.svelte";
  import Stats from "./screens/Stats.svelte";
  import Settings from "./screens/Settings.svelte";

  /** @type {"arsenal" | "drill" | "stats" | "settings"} */
  let tab = $state("arsenal");

  const tabs = [
    { id: "arsenal", label: "Arsenal", icon: '<path d="M4 6h16M4 12h16M4 18h16"/>' },
    { id: "drill", label: "Drill", icon: '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M12 8v8M8 12h8"/>' },
    { id: "stats", label: "Progress", icon: '<path d="M18 20V10M12 20V4M6 20v-6"/>' },
    { id: "settings", label: "Settings", icon: '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 00.33 1.82l.06.06a2 2 0 010 2.83 2 2 0 01-2.83 0l-.06-.06a1.65 1.65 0 00-1.82-.33 1.65 1.65 0 00-1 1.51V21a2 2 0 01-4 0v-.09A1.65 1.65 0 009 19.4a1.65 1.65 0 00-1.82.33l-.06.06a2 2 0 01-2.83-2.83l.06-.06A1.65 1.65 0 004.68 15a1.65 1.65 0 00-1.51-1H3a2 2 0 010-4h.09A1.65 1.65 0 004.6 9a1.65 1.65 0 00-.33-1.82l-.06-.06a2 2 0 012.83-2.83l.06.06A1.65 1.65 0 009 4.68a1.65 1.65 0 001-1.51V3a2 2 0 014 0v.09a1.65 1.65 0 001 1.51 1.65 1.65 0 001.82-.33l.06-.06a2 2 0 012.83 2.83l-.06.06A1.65 1.65 0 0019.4 9a1.65 1.65 0 001.51 1H21a2 2 0 010 4h-.09a1.65 1.65 0 00-1.51 1z"/>' },
  ];
</script>

<div class="app">
  <main class="app-content">
    {#if tab === "arsenal"}
      <Arsenal />
    {:else if tab === "drill"}
      <Drill />
    {:else if tab === "stats"}
      <Stats />
    {:else}
      <Settings />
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
