defmodule Breakdex.SyncLogEntry do
  @moduledoc """
  Schema for the sync log — an append-only ledger of mutations.

  Each row records a single change (insert, update, or delete) made by a
  specific `client_id`.  The `server_seq` is assigned on the server side
  during push processing so that clients can pull changes incrementally.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :id, autogenerate: true}

  schema "sync_log" do
    field :entity_id, :binary_id
    field :entity_table, :string
    field :action, :string
    field :payload, :map
    field :client_id, :string
    field :server_seq, :integer
    field :inserted_at, :utc_datetime
  end

  @required_fields ~w(entity_id entity_table action client_id)a
  @optional_fields ~w(payload server_seq inserted_at)a

  @doc "Changeset for recording a sync log entry."
  def changeset(entry, attrs) do
    entry
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:action, ~w(insert update delete))
    |> validate_inclusion(:entity_table, ~w(moves fsrs_cards reviews))
    |> put_inserted_at()
  end

  defp put_inserted_at(changeset) do
    case get_field(changeset, :inserted_at) do
      nil -> put_change(changeset, :inserted_at, DateTime.utc_now() |> DateTime.truncate(:second))
      _ -> changeset
    end
  end
end
