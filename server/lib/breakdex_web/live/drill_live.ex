defmodule BreakdexWeb.DrillLive do
  @moduledoc """
  LiveView for the Drill screen — FSRS-powered flashcard review.

  Displays due cards one at a time. The user reveals the card, then rates
  their recall with Again/Hard/Good/Easy. The FSRS algorithm schedules
  the next review accordingly.

  Uses the same CSS class names as the Tauri/Svelte frontend.
  """
  use BreakdexWeb, :live_view

  alias Breakdex.Fsrs

  @ratings ["again", "hard", "good", "easy"]

  @impl true
  def mount(_params, _session, socket) do
    cards = Breakdex.Reviews.due_cards()

    {:ok,
     assign(socket,
       page_title: "Drill",
       cards: cards,
       index: 0,
       revealed: false,
       reviewed: 0,
       loading: false
     )}
  end

  @impl true
  def handle_event("reveal", _params, socket) do
    {:noreply, assign(socket, revealed: true)}
  end

  def handle_event("rate", %{"rating" => rating}, socket) do
    current = Enum.at(socket.assigns.cards, socket.assigns.index)

    if current do
      now = DateTime.utc_now()
      updated_card = Fsrs.review(current.fsrs_card, rating, now)

      # Persist the updated card and record the review
      Breakdex.Reviews.save_card_review(current.entity_id, updated_card, rating)

      {:noreply,
       socket
       |> assign(
         index: socket.assigns.index + 1,
         revealed: false,
         reviewed: socket.assigns.reviewed + 1
       )}
    else
      {:noreply, socket}
    end
  end

  def handle_event("reload", _params, socket) do
    cards = Breakdex.Reviews.due_cards()

    {:noreply,
     assign(socket,
       cards: cards,
       index: 0,
       revealed: false,
       reviewed: 0
     )}
  end

  defp current_card(cards, index), do: Enum.at(cards, index)
  defp session_done?(cards, index), do: cards == [] || index >= length(cards)

  @impl true
  def render(assigns) do
    assigns =
      assigns
      |> assign(:ratings, @ratings)
      |> assign(:current, current_card(assigns.cards, assigns.index))
      |> assign(:session_done, session_done?(assigns.cards, assigns.index))
      |> assign(:state_labels, Fsrs.state_labels())
      |> assign(:total, length(assigns.cards))
      |> assign(:progress_pct,
        if(assigns.cards != [],
          do: (assigns.index + 1) / length(assigns.cards) * 100,
          else: 0
        )
      )

    ~H"""
    <div :if={@loading} class="screen center">
      <div class="spinner"></div>
    </div>

    <div :if={!@loading && @session_done} class="screen center">
      <div class="completion-card">
        <div class="completion-icon">&#10003;</div>
        <h2>{if @reviewed > 0, do: "Session Complete!", else: "All Caught Up"}</h2>
        <p>
          {if @reviewed > 0 do
            "You reviewed #{@reviewed} move#{if @reviewed != 1, do: "s", else: ""}."
          else
            "No moves are due for review right now."
          end}
        </p>
        <button class="btn primary" phx-click="reload">
          {if @reviewed > 0, do: "Review Again", else: "Refresh"}
        </button>
      </div>
    </div>

    <div :if={!@loading && !@session_done} class="screen">
      <div class="screen-header">
        <h1>Drill</h1>
        <span class="badge">{@index + 1} / {@total}</span>
      </div>

      <div class="drill-progress">
        <div class="drill-progress-bar" style={"width: #{@progress_pct}%"}></div>
      </div>

      <div
        :if={@current}
        class="flashcard"
        phx-click={unless @revealed, do: "reveal"}
        role="button"
        tabindex="0"
      >
        <div class={"category-tag #{@current.category}"}>{@current.category}</div>
        <div class="flashcard-state">{Map.get(@state_labels, @current.fsrs_card.state, "New")}</div>

        <h2 :if={@revealed} class="flashcard-name">{@current.name}</h2>
        <p :if={@revealed && @current[:notes]} class="flashcard-notes">{@current.notes}</p>

        <h2 :if={!@revealed} class="flashcard-name">Tap to reveal</h2>
        <p :if={!@revealed} class="flashcard-hint">Visualize the move, then tap</p>
      </div>

      <div :if={@revealed} class="rating-row">
        <button
          :for={r <- @ratings}
          class={"btn rating-btn #{r}"}
          phx-click="rate"
          phx-value-rating={r}
        >
          {r}
        </button>
      </div>
    </div>
    """
  end
end
