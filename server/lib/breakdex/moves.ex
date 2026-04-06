defmodule Breakdex.Moves do
  @moduledoc """
  Context module for managing breakdancing moves and their FSRS cards.

  Every newly created move automatically gets a companion `FsrsCard` so
  the spaced-repetition scheduler can immediately schedule it.
  """

  import Ecto.Query
  alias Breakdex.{Move, FsrsCard, Repo}

  # ── Queries ────────────────────────────────────────────────────────

  @doc "Returns all non-deleted moves, ordered by name."
  def list_moves do
    Move
    |> where([m], is_nil(m.deleted_at))
    |> order_by(:name)
    |> Repo.all()
  end

  @doc "Returns all non-deleted moves with their FSRS card preloaded."
  def list_moves_with_cards do
    Move
    |> where([m], is_nil(m.deleted_at))
    |> order_by(:name)
    |> preload(:fsrs_card)
    |> Repo.all()
  end

  @doc "Fetches a single move by ID, or `nil`."
  def get_move(id), do: Repo.get(Move, id)

  @doc "Fetches a single move by ID with its FSRS card preloaded."
  def get_move_with_card(id) do
    Move
    |> Repo.get(id)
    |> Repo.preload(:fsrs_card)
  end

  # ── Mutations ──────────────────────────────────────────────────────

  @doc """
  Creates a move and its companion FSRS card inside a single transaction.

  Returns `{:ok, move}` with the `:fsrs_card` association preloaded, or
  `{:error, changeset}` on validation failure.
  """
  def create_move(attrs) do
    Ecto.Multi.new()
    |> Ecto.Multi.insert(:move, Move.changeset(%Move{}, attrs))
    |> Ecto.Multi.insert(:fsrs_card, fn %{move: move} ->
      %FsrsCard{entity_id: move.id}
      |> FsrsCard.changeset(FsrsCard.new_defaults())
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{move: move, fsrs_card: card}} ->
        {:ok, %{move | fsrs_card: card}}

      {:error, :move, changeset, _changes} ->
        {:error, changeset}

      {:error, :fsrs_card, changeset, _changes} ->
        {:error, changeset}
    end
  end

  @doc "Updates an existing move."
  def update_move(%Move{} = move, attrs) do
    move
    |> Move.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Soft-deletes a move by setting `deleted_at`.

  The FSRS card and reviews remain in the database for historical
  purposes but the move will no longer appear in `list_moves/0`.
  """
  def soft_delete_move(%Move{} = move) do
    move
    |> Ecto.Changeset.change(deleted_at: DateTime.utc_now() |> DateTime.truncate(:second))
    |> Repo.update()
  end

  @doc "Hard-deletes a move and cascades to its FSRS card and reviews."
  def delete_move(%Move{} = move), do: Repo.delete(move)

  def delete_move(id) when is_binary(id) do
    case get_move(id) do
      nil -> {:error, :not_found}
      move -> delete_move(move)
    end
  end

  # ── FSRS card helpers ──────────────────────────────────────────────

  @doc "Returns the FSRS card for a given move ID."
  def get_fsrs_card(move_id) do
    Repo.get(FsrsCard, move_id)
  end

  @doc "Updates the FSRS card for a move (called after FSRS scheduling)."
  def update_fsrs_card(%FsrsCard{} = card, attrs) do
    card
    |> FsrsCard.changeset(attrs)
    |> Repo.update()
  end
end
