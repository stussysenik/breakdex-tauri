defmodule Breakdex.Review do
  @moduledoc """
  Schema for a review event — each time the user rates a move during
  a spaced-repetition session.

  ## Rating values (FSRS standard)

  | value | meaning |
  |-------|---------|
  | 1     | Again   |
  | 2     | Hard    |
  | 3     | Good    |
  | 4     | Easy    |
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "reviews" do
    field :rating, :integer
    field :reviewed_at, :utc_datetime

    belongs_to :move, Breakdex.Move
  end

  @required_fields ~w(move_id rating)a
  @optional_fields ~w(reviewed_at)a

  @doc "Changeset for recording a review."
  def changeset(review, attrs) do
    review
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:rating, 1..4)
    |> put_reviewed_at()
    |> foreign_key_constraint(:move_id)
  end

  defp put_reviewed_at(changeset) do
    case get_field(changeset, :reviewed_at) do
      nil -> put_change(changeset, :reviewed_at, DateTime.utc_now() |> DateTime.truncate(:second))
      _ -> changeset
    end
  end
end
