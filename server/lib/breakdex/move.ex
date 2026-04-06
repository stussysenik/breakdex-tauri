defmodule Breakdex.Move do
  @moduledoc """
  Schema for a breakdancing move (toprock, footwork, freeze, power, etc.).

  Each move belongs to a `category` and can optionally carry a `video_url`
  and free-form `notes`.  Soft-deletion is supported via `deleted_at`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "moves" do
    field :name, :string
    field :category, :string, default: "other"
    field :video_url, :string
    field :notes, :string
    field :deleted_at, :utc_datetime

    has_one :fsrs_card, Breakdex.FsrsCard, foreign_key: :entity_id
    has_many :reviews, Breakdex.Review

    timestamps(type: :utc_datetime)
  end

  @required_fields ~w(name)a
  @optional_fields ~w(category video_url notes deleted_at)a

  @doc "Changeset for creating or updating a move."
  def changeset(move, attrs) do
    move
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:category, ~w(footwork freeze power toprock combo other))
  end
end
