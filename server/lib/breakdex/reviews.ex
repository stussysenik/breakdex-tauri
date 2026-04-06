defmodule Breakdex.Reviews do
  @moduledoc """
  Context module for recording reviews and querying review statistics.

  Provides aggregate queries that power the dashboard: total reviews,
  reviews today, distribution by FSRS state, and per-category mastery.
  """

  import Ecto.Query
  alias Breakdex.{Review, FsrsCard, Move, Repo}

  # ── Mutations ──────────────────────────────────────────────────────

  @doc "Records a new review for a move."
  def create_review(attrs) do
    %Review{}
    |> Review.changeset(attrs)
    |> Repo.insert()
  end

  # ── Queries ────────────────────────────────────────────────────────

  @doc "Returns all reviews, most recent first."
  def list_reviews do
    Review
    |> order_by(desc: :reviewed_at)
    |> Repo.all()
  end

  @doc "Returns all reviews for a specific move."
  def list_reviews_for_move(move_id) do
    Review
    |> where([r], r.move_id == ^move_id)
    |> order_by(desc: :reviewed_at)
    |> Repo.all()
  end

  # ── Stats ──────────────────────────────────────────────────────────

  @doc "Returns the total number of reviews ever recorded."
  def total_reviews do
    Repo.aggregate(Review, :count)
  end

  @doc "Returns the number of reviews recorded today (UTC)."
  def reviews_today do
    today_start = Date.utc_today() |> DateTime.new!(~T[00:00:00], "Etc/UTC")

    Review
    |> where([r], r.reviewed_at >= ^today_start)
    |> Repo.aggregate(:count)
  end

  @doc """
  Returns a map of FSRS state => count for all non-deleted moves.

  Example: `%{0 => 5, 1 => 3, 2 => 10, 3 => 1}`
  """
  def count_by_state do
    FsrsCard
    |> join(:inner, [c], m in Move, on: c.entity_id == m.id)
    |> where([c, m], is_nil(m.deleted_at))
    |> group_by([c], c.state)
    |> select([c], {c.state, count(c.entity_id)})
    |> Repo.all()
    |> Map.new()
  end

  @doc """
  Returns per-category mastery stats for non-deleted moves.

  Each entry is a map with:
  - `:category` — the move category
  - `:total` — total moves in that category
  - `:mastered` — moves in FSRS state 2 (Review, i.e. "learned")

  Example:
      [
        %{category: "toprock", total: 8, mastered: 5},
        %{category: "footwork", total: 12, mastered: 3}
      ]
  """
  def category_mastery do
    FsrsCard
    |> join(:inner, [c], m in Move, on: c.entity_id == m.id)
    |> where([c, m], is_nil(m.deleted_at))
    |> group_by([c, m], m.category)
    |> select([c, m], %{
      category: m.category,
      total: count(c.entity_id),
      mastered: sum(fragment("CASE WHEN ? = 2 THEN 1 ELSE 0 END", c.state))
    })
    |> Repo.all()
  end

  # ── Functions expected by LiveViews ───────────────────────────────

  @doc """
  Returns non-deleted moves whose FSRS card is due (due <= now),
  with `:fsrs_card` preloaded.  Used by `DrillLive`.
  """
  def due_cards do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    Move
    |> join(:inner, [m], c in FsrsCard, on: c.entity_id == m.id)
    |> where([m, c], is_nil(m.deleted_at) and c.due <= ^now)
    |> order_by([m, c], asc: c.due)
    |> preload(:fsrs_card)
    |> Repo.all()
  end

  @doc """
  Persists an updated FSRS card and records the review in one transaction.

  - `entity_id` — the move's UUID (also the FSRS card's primary key)
  - `updated_card_attrs` — map of FSRS fields produced by the FSRS algorithm
  - `rating` — string ("again", "hard", "good", "easy") or integer (1..4)
  """
  def save_card_review(entity_id, updated_card_attrs, rating) do
    card = Repo.get!(FsrsCard, entity_id)
    rating_int = rating_to_int(rating)

    Ecto.Multi.new()
    |> Ecto.Multi.update(:card, FsrsCard.changeset(card, Map.new(updated_card_attrs)))
    |> Ecto.Multi.insert(:review, Review.changeset(%Review{}, %{
      move_id: entity_id,
      rating: rating_int,
      reviewed_at: DateTime.utc_now() |> DateTime.truncate(:second)
    }))
    |> Repo.transaction()
  end

  @doc """
  Returns aggregated stats for StatsLive.

  Shape:

      %{
        total_reviews: integer,
        today_reviews: integer,
        cards_by_state: [%{state: integer, count: integer}],
        category_mastery: [%{category: string, total: integer, mastered: integer}]
      }
  """
  def get_stats do
    %{
      total_reviews: total_reviews(),
      today_reviews: reviews_today(),
      cards_by_state: cards_by_state_list(),
      category_mastery: category_mastery()
    }
  end

  @doc """
  Returns cards-by-state as a list of `%{state: integer, count: integer}` maps.
  """
  def cards_by_state_list do
    FsrsCard
    |> join(:inner, [c], m in Move, on: c.entity_id == m.id)
    |> where([c, m], is_nil(m.deleted_at))
    |> group_by([c], c.state)
    |> select([c], %{state: c.state, count: count(c.entity_id)})
    |> Repo.all()
  end

  # ── Private helpers ────────────────────────────────────────────────

  defp rating_to_int("again"), do: 1
  defp rating_to_int("hard"), do: 2
  defp rating_to_int("good"), do: 3
  defp rating_to_int("easy"), do: 4
  defp rating_to_int(int) when is_integer(int), do: int
end
