<script>
  import { exportDataAsJson, exportReviewsAsCsv, sync } from "../sync.js";

  let syncing = $state(false);
  let syncResult = $state("");
  let serverUrl = $state(localStorage.getItem("breakdex_server_url") || "http://localhost:4000");

  async function handleSync() {
    syncing = true;
    syncResult = "";
    localStorage.setItem("breakdex_server_url", serverUrl);
    try {
      const result = await sync({ serverUrl });
      syncResult = result.pushed && result.pulled
        ? "Sync complete!"
        : `Push: ${result.pushed ? "ok" : "failed"}, Pull: ${result.pulled ? "ok" : "failed"}`;
    } catch (e) {
      syncResult = `Error: ${e instanceof Error ? e.message : "unknown"}`;
    }
    syncing = false;
  }

  async function handleExportJson() {
    const json = await exportDataAsJson();
    download("breakdex-export.json", json, "application/json");
  }

  async function handleExportCsv() {
    const csv = await exportReviewsAsCsv();
    download("breakdex-reviews.csv", csv, "text/csv");
  }

  /**
   * @param {string} filename
   * @param {string} content
   * @param {string} mime
   */
  function download(filename, content, mime) {
    const blob = new Blob([content], { type: mime });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    a.click();
    URL.revokeObjectURL(url);
  }
</script>

<div class="screen">
  <div class="screen-header">
    <h1>Settings</h1>
  </div>

  <h3>Sync</h3>
  <div class="card add-form">
    <input
      placeholder="Server URL"
      bind:value={serverUrl}
    />
    <button class="btn primary" onclick={handleSync} disabled={syncing}>
      {syncing ? "Syncing..." : "Sync Now"}
    </button>
    {#if syncResult}
      <p class="sync-result">{syncResult}</p>
    {/if}
  </div>

  <h3>Data Ownership</h3>
  <div class="export-row">
    <button class="btn" onclick={handleExportJson}>
      Export All Data (JSON)
    </button>
    <button class="btn" onclick={handleExportCsv}>
      Export Reviews (CSV)
    </button>
  </div>

  <div class="ownership-note">
    Your data lives on your device first. Sync is optional.
    Export anytime — you own everything.
  </div>
</div>

<style>
  .sync-result {
    font-family: var(--font-mono);
    font-size: 12px;
    color: var(--text-2);
  }
  .export-row {
    display: flex;
    gap: 8px;
    margin-bottom: 16px;
  }
  .ownership-note {
    margin-top: 24px;
    padding: 16px;
    background: var(--accent-soft);
    border-radius: var(--radius);
    font-size: 13px;
    color: var(--text-2);
    line-height: 1.6;
  }
</style>
