defmodule BreakdexWeb.StatsLive do
  @moduledoc """
  LiveView for the Stats/Progress screen — displays card counts by state,
  total reviews, today's reviews, and category mastery percentages.

  Uses the same CSS class names as the Tauri/Svelte frontend.
  """
  use BreakdexWeb, :live_view

  alias Breakdex.Fsrs

  @impl true
  def mount(_params, _session, socket) do
    stats = Breakdex.Reviews.get_stats()

    {:ok,
     assign(socket,
       page_title: "Progress",
       stats: stats,
       state_labels: Fsrs.state_labels()
     )}
  end

  defp total_cards(stats) do
    stats.cards_by_state
    |> Enum.reduce(0, fn %{count: c}, acc -> acc + c end)
  end

  defp state_count(cards_by_state, state) do
    case Enum.find(cards_by_state, fn c -> c.state == state end) do
      nil -> 0
      %{count: c} -> c
    end
  end

  defp state_pct(cards_by_state, state, total) do
    if total > 0 do
      count = state_count(cards_by_state, state)
      count / total * 100
    else
      0
    end
  end

  defp mastery_pct(%{total: total, mastered: mastered}) when total > 0 do
    round(mastered / total * 100)
  end

  defp mastery_pct(_), do: 0

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :total_cards, total_cards(assigns.stats))

    ~H"""
    <div :if={!@stats} class="screen center">
      <div class="spinner"></div>
    </div>

    <div :if={@stats} class="screen">
      <div class="screen-header">
        <h1>Progress</h1>
      </div>

      <div class="stats-grid">
        <div class="stat-card">
          <div class="stat-value">{@total_cards}</div>
          <div class="stat-label">Moves</div>
        </div>
        <div class="stat-card">
          <div class="stat-value">{@stats.total_reviews}</div>
          <div class="stat-label">Reviews</div>
        </div>
        <div class="stat-card highlight">
          <div class="stat-value">{@stats.today_reviews}</div>
          <div class="stat-label">Today</div>
        </div>
      </div>

      <h3>Cards by State</h3>
      <div class="state-bars">
        <div :for={state <- [0, 1, 2, 3]} class="state-bar-row">
          <span class="state-label">{Map.get(@state_labels, state)}</span>
          <div class="state-bar">
            <div
              class={"state-bar-fill state-#{state}"}
              style={"width: #{state_pct(@stats.cards_by_state, state, @total_cards)}%"}
            >
            </div>
          </div>
          <span class="state-count">{state_count(@stats.cards_by_state, state)}</span>
        </div>
      </div>

      <h3>Category Mastery</h3>
      <div class="mastery-list">
        <div :for={cm <- @stats.category_mastery} class="mastery-row">
          <span class={"category-tag #{cm.category}"}>{cm.category}</span>
          <div class="mastery-bar">
            <div class="mastery-bar-fill" style={"width: #{mastery_pct(cm)}%"}></div>
          </div>
          <span class="mastery-pct">{mastery_pct(cm)}%</span>
        </div>

        <div :if={@stats.category_mastery == []} class="empty">
          Add moves to see mastery progress.
        </div>
      </div>
    </div>
    """
  end
end
