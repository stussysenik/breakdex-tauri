defmodule Breakdex.FsrsCard do
  @moduledoc """
  Schema for a Free Spaced Repetition Scheduler (FSRS) card.

  Each card is 1-to-1 with a `Move` (keyed by `entity_id`).  The fields
  track FSRS algorithm state: stability, difficulty, repetition counts,
  lapse counts, and scheduling metadata.

  ## FSRS state values

  | value | meaning  |
  |-------|----------|
  | 0     | New      |
  | 1     | Learning |
  | 2     | Review   |
  | 3     | Re-learn |
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:entity_id, :binary_id, autogenerate: false}
  @foreign_key_type :binary_id

  schema "fsrs_cards" do
    field :due, :utc_datetime
    field :stability, :float, default: 0.0
    field :difficulty, :float, default: 0.0
    field :elapsed_days, :integer, default: 0
    field :scheduled_days, :integer, default: 0
    field :reps, :integer, default: 0
    field :lapses, :integer, default: 0
    field :state, :integer, default: 0
    field :last_review, :utc_datetime

    belongs_to :move, Breakdex.Move,
      foreign_key: :entity_id,
      references: :id,
      define_field: false
  end

  @fields ~w(due stability difficulty elapsed_days scheduled_days reps lapses state last_review)a

  @doc "Changeset for creating or updating an FSRS card."
  def changeset(card, attrs) do
    card
    |> cast(attrs, @fields)
    |> validate_number(:stability, greater_than_or_equal_to: 0)
    |> validate_number(:difficulty, greater_than_or_equal_to: 0)
    |> validate_inclusion(:state, 0..3)
  end

  @doc "Returns default attrs for a brand-new FSRS card."
  def new_defaults do
    %{
      due: DateTime.utc_now() |> DateTime.truncate(:second),
      stability: 0.0,
      difficulty: 0.0,
      elapsed_days: 0,
      scheduled_days: 0,
      reps: 0,
      lapses: 0,
      state: 0,
      last_review: nil
    }
  end
end
