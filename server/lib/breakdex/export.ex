defmodule Breakdex.Export do
  @moduledoc """
  Context module for exporting breakdex data as JSON or CSV.

  Provides full-database dumps suitable for backup, migration, or
  analytics.  All queries exclude soft-deleted moves by default.
  """

  import Ecto.Query
  alias Breakdex.{Move, FsrsCard, Review, SyncLogEntry, Repo}

  # ── JSON export ────────────────────────────────────────────────────

  @doc """
  Returns a complete snapshot of all data as a JSON-serialisable map.

  Includes moves (with embedded FSRS cards), reviews, and sync log.
  """
  def to_json do
    %{
      exported_at: DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601(),
      moves: export_moves(),
      reviews: export_reviews(),
      sync_log: export_sync_log()
    }
  end

  @doc "Encodes the full export as a JSON string."
  def to_json_string do
    Jason.encode!(to_json(), pretty: true)
  end

  @doc """
  Returns a full dump of moves, cards, and reviews as a map.

  Used by `ExportController.json_export/2`.
  """
  def full_dump do
    %{
      moves: export_moves(),
      cards: export_fsrs_cards(),
      reviews: export_reviews()
    }
  end

  # ── CSV export ─────────────────────────────────────────────────────

  @doc """
  Returns a map of CSV strings keyed by table name.

      %{
        "moves" => "id,name,category,...\\n...",
        "fsrs_cards" => "entity_id,due,...\\n...",
        "reviews" => "id,move_id,rating,...\\n..."
      }
  """
  def to_csv do
    %{
      "moves" => moves_csv(),
      "fsrs_cards" => fsrs_cards_csv(),
      "reviews" => reviews_csv()
    }
  end

  # ── Data accessors ──────────────────────────────────────────────────

  defp export_moves do
    Move
    |> where([m], is_nil(m.deleted_at))
    |> order_by(:name)
    |> preload(:fsrs_card)
    |> Repo.all()
    |> Enum.map(fn move ->
      %{
        id: move.id,
        name: move.name,
        category: move.category,
        video_url: move.video_url,
        notes: move.notes,
        inserted_at: to_iso(move.inserted_at),
        updated_at: to_iso(move.updated_at),
        fsrs_card: format_card(move.fsrs_card)
      }
    end)
  end

  defp export_fsrs_cards do
    FsrsCard
    |> join(:inner, [c], m in Move, on: c.entity_id == m.id)
    |> where([c, m], is_nil(m.deleted_at))
    |> Repo.all()
    |> Enum.map(&format_card/1)
  end

  defp export_reviews do
    Review
    |> order_by(desc: :reviewed_at)
    |> preload(:move)
    |> Repo.all()
    |> Enum.map(fn r ->
      %{
        id: r.id,
        move_id: r.move_id,
        move_name: if(r.move, do: r.move.name),
        rating: r.rating,
        reviewed_at: to_iso(r.reviewed_at)
      }
    end)
  end

  defp export_sync_log do
    SyncLogEntry
    |> order_by(:id)
    |> Repo.all()
    |> Enum.map(fn e ->
      %{
        id: e.id,
        entity_id: e.entity_id,
        entity_table: e.entity_table,
        action: e.action,
        payload: e.payload,
        client_id: e.client_id,
        server_seq: e.server_seq,
        inserted_at: to_iso(e.inserted_at)
      }
    end)
  end

  defp format_card(nil), do: nil

  defp format_card(card) do
    %{
      due: to_iso(card.due),
      stability: card.stability,
      difficulty: card.difficulty,
      elapsed_days: card.elapsed_days,
      scheduled_days: card.scheduled_days,
      reps: card.reps,
      lapses: card.lapses,
      state: card.state,
      last_review: to_iso(card.last_review)
    }
  end

  defp to_iso(nil), do: nil
  defp to_iso(%DateTime{} = dt), do: DateTime.to_iso8601(dt)

  # ── CSV formatting ─────────────────────────────────────────────────

  defp moves_csv do
    headers = ~w(id name category video_url notes inserted_at updated_at)
    rows =
      Move
      |> where([m], is_nil(m.deleted_at))
      |> order_by(:name)
      |> Repo.all()
      |> Enum.map(fn m ->
        [m.id, m.name, m.category, m.video_url, m.notes, to_iso(m.inserted_at), to_iso(m.updated_at)]
      end)

    build_csv(headers, rows)
  end

  defp fsrs_cards_csv do
    headers = ~w(entity_id due stability difficulty elapsed_days scheduled_days reps lapses state last_review)
    rows =
      FsrsCard
      |> join(:inner, [c], m in Move, on: c.entity_id == m.id)
      |> where([c, m], is_nil(m.deleted_at))
      |> Repo.all()
      |> Enum.map(fn c ->
        [c.entity_id, to_iso(c.due), c.stability, c.difficulty, c.elapsed_days,
         c.scheduled_days, c.reps, c.lapses, c.state, to_iso(c.last_review)]
      end)

    build_csv(headers, rows)
  end

  @doc "Returns reviews as a CSV string. Used by `ExportController.csv_export/2`."
  def reviews_csv do
    headers = ~w(id move_id rating reviewed_at)
    rows =
      Review
      |> order_by(desc: :reviewed_at)
      |> Repo.all()
      |> Enum.map(fn r ->
        [r.id, r.move_id, r.rating, to_iso(r.reviewed_at)]
      end)

    build_csv(headers, rows)
  end

  defp build_csv(headers, rows) do
    header_line = Enum.join(headers, ",")

    data_lines =
      Enum.map(rows, fn row ->
        row
        |> Enum.map(&csv_escape/1)
        |> Enum.join(",")
      end)

    Enum.join([header_line | data_lines], "\n")
  end

  defp csv_escape(nil), do: ""
  defp csv_escape(value) when is_binary(value) do
    if String.contains?(value, [",", "\"", "\n"]) do
      "\"" <> String.replace(value, "\"", "\"\"") <> "\""
    else
      value
    end
  end
  defp csv_escape(value), do: to_string(value)
end
