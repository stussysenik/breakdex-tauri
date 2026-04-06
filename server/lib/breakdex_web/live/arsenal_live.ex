defmodule BreakdexWeb.ArsenalLive do
  @moduledoc """
  LiveView for the Arsenal screen — browse, add, filter, and delete moves.

  Uses the same CSS class names as the Tauri/Svelte frontend so the Lightning
  design system applies consistently across both clients.
  """
  use BreakdexWeb, :live_view

  @categories ["footwork", "freeze", "power", "toprock", "combo", "other"]

  @impl true
  def mount(_params, _session, socket) do
    moves = Breakdex.Moves.list_moves()

    {:ok,
     assign(socket,
       page_title: "Arsenal",
       moves: moves,
       filter: "all",
       show_add: false,
       form: to_form(%{"name" => "", "category" => "footwork", "video_url" => ""})
     )}
  end

  @impl true
  def handle_event("filter", %{"category" => category}, socket) do
    {:noreply, assign(socket, filter: category)}
  end

  def handle_event("toggle_add", _params, socket) do
    {:noreply, assign(socket, show_add: !socket.assigns.show_add)}
  end

  def handle_event("add_move", %{"name" => name, "category" => category, "video_url" => video_url}, socket) do
    name = String.trim(name)

    if name == "" do
      {:noreply, put_flash(socket, :error, "Move name cannot be empty.")}
    else
      video = if video_url == "", do: nil, else: video_url

      case Breakdex.Moves.create_move(%{name: name, category: category, video_url: video}) do
        {:ok, _move} ->
          moves = Breakdex.Moves.list_moves()

          {:noreply,
           socket
           |> assign(moves: moves, show_add: false)
           |> assign(form: to_form(%{"name" => "", "category" => "footwork", "video_url" => ""}))
           |> put_flash(:info, "Move added!")}

        {:error, _changeset} ->
          {:noreply, put_flash(socket, :error, "Failed to add move.")}
      end
    end
  end

  def handle_event("delete_move", %{"id" => id}, socket) do
    case Breakdex.Moves.delete_move(id) do
      {:ok, _} ->
        moves = Breakdex.Moves.list_moves()
        {:noreply, assign(socket, moves: moves) |> put_flash(:info, "Move deleted.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to delete move.")}
    end
  end

  defp filtered_moves(moves, "all"), do: moves
  defp filtered_moves(moves, category), do: Enum.filter(moves, &(&1.category == category))

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :categories, @categories)
    assigns = assign(assigns, :filtered, filtered_moves(assigns.moves, assigns.filter))

    ~H"""
    <div class="screen">
      <div class="screen-header">
        <h1>Arsenal</h1>
        <span class="badge">{length(@moves)} moves</span>
      </div>

      <div class="filter-row">
        <button
          class={"chip #{if @filter == "all", do: "active", else: ""}"}
          phx-click="filter"
          phx-value-category="all"
        >
          All
        </button>
        <button
          :for={cat <- @categories}
          class={"chip #{if @filter == cat, do: "active", else: ""}"}
          phx-click="filter"
          phx-value-category={cat}
        >
          {cat}
        </button>
      </div>

      <div :if={@show_add} class="card add-form">
        <.form for={@form} phx-submit="add_move">
          <input
            type="text"
            name="name"
            value={@form["name"].value}
            placeholder="Move name"
            autofocus
          />
          <select name="category">
            <option
              :for={c <- @categories}
              value={c}
              selected={@form["category"].value == c}
            >
              {c}
            </option>
          </select>
          <input
            type="text"
            name="video_url"
            value={@form["video_url"].value}
            placeholder="Video URL (optional)"
          />
          <div class="btn-row">
            <button type="submit" class="btn primary">Add Move</button>
            <button type="button" class="btn" phx-click="toggle_add">Cancel</button>
          </div>
        </.form>
      </div>

      <div class="move-list">
        <div :for={m <- @filtered} class="card move-card">
          <div class="move-info">
            <span class="move-name">{m.name}</span>
            <span class={"category-tag #{m.category}"}>{m.category}</span>
          </div>
          <button
            class="btn-icon danger"
            title="Delete"
            phx-click="delete_move"
            phx-value-id={m.id}
            data-confirm="Delete this move?"
          >
            &times;
          </button>
        </div>

        <div :if={@filtered == []} class="empty">
          {if @moves == [],
            do: "No moves yet. Add your first move!",
            else: "No moves in this category."}
        </div>
      </div>

      <button :if={!@show_add} class="fab" phx-click="toggle_add">+</button>
    </div>
    """
  end
end
