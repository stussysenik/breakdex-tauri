defmodule Breakdex.Sync do
  @moduledoc """
  Context module for push/pull sync between the Tauri frontend and the
  Phoenix backend.

  ## Protocol

  1. **Push** — the client sends a list of local mutations (inserts,
     updates, deletes) along with its `client_id`.  Each entry is written
     to `sync_log` with an auto-incrementing `server_seq`.

  2. **Pull** — the client sends its last known `server_seq`.  The server
     returns all `sync_log` entries with `server_seq` greater than that
     value, excluding entries originating from the same `client_id` (to
     avoid echoing the client's own changes back).
  """

  import Ecto.Query
  alias Breakdex.{SyncLogEntry, Repo}

  @doc """
  Pushes a batch of client mutations into the sync log.

  Each entry in `entries` should be a map with:
  - `entity_id` (UUID string)
  - `entity_table` ("moves", "fsrs_cards", or "reviews")
  - `action` ("insert", "update", or "delete")
  - `payload` (map of changed fields, optional for deletes)
  - `client_id` (string identifying the client)

  Returns `{:ok, [%SyncLogEntry{}]}` with the persisted entries
  (including their assigned `server_seq` values).
  """
  def push(entries) when is_list(entries) do
    Repo.transaction(fn ->
      Enum.map(entries, fn entry_attrs ->
        # server_seq is the sync_log primary key (bigserial), assigned by Postgres
        changeset = SyncLogEntry.changeset(%SyncLogEntry{}, entry_attrs)

        case Repo.insert(changeset) do
          {:ok, entry} ->
            # Use the auto-generated id as server_seq for ordering
            entry
            |> Ecto.Changeset.change(server_seq: entry.id)
            |> Repo.update!()

          {:error, changeset} ->
            Repo.rollback(changeset)
        end
      end)
    end)
  end

  @doc """
  Pulls sync log entries newer than `since_seq` that did **not**
  originate from `client_id`.

  Returns a list of `%SyncLogEntry{}` structs ordered by `server_seq`.
  """
  def pull(client_id, since_seq \\ 0) do
    SyncLogEntry
    |> where([e], e.server_seq > ^since_seq)
    |> where([e], e.client_id != ^client_id)
    |> order_by(:server_seq)
    |> Repo.all()
  end

  @doc "Returns the latest `server_seq` value, or 0 if the log is empty."
  def latest_seq do
    SyncLogEntry
    |> select([e], max(e.server_seq))
    |> Repo.one() || 0
  end

  # ── Controller-facing API ──────────────────────────────────────────

  @doc """
  Applies a batch of changes from a client.

  This is the entry point used by `SyncController.push/2`.  Each change
  map is normalised into a `SyncLogEntry` and persisted.

  Returns `{:ok, count}` with the number of entries applied.
  """
  def apply_changes(changes, client_id) when is_list(changes) and is_binary(client_id) do
    entries =
      Enum.map(changes, fn change ->
        %{
          entity_id: Map.get(change, "entity_id"),
          entity_table: normalise_table(Map.get(change, "entity_type")),
          action: normalise_action(Map.get(change, "action")),
          payload: Map.get(change, "data"),
          client_id: client_id
        }
      end)

    case push(entries) do
      {:ok, persisted} -> {:ok, length(persisted)}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Returns all sync log entries created after `since` (a `DateTime`).

  Used by `SyncController.pull/2`.
  """
  def changes_since(%DateTime{} = since) do
    SyncLogEntry
    |> where([e], e.inserted_at > ^since)
    |> order_by(:id)
    |> Repo.all()
    |> Enum.map(fn e ->
      %{
        entity_type: e.entity_table,
        entity_id: e.entity_id,
        action: e.action,
        data: e.payload,
        timestamp: e.inserted_at |> DateTime.to_iso8601(),
        client_id: e.client_id
      }
    end)
  end

  # ── Private helpers ────────────────────────────────────────────────

  # The client sends "move"/"card"/"review" but we store the table name.
  defp normalise_table("move"), do: "moves"
  defp normalise_table("card"), do: "fsrs_cards"
  defp normalise_table("review"), do: "reviews"
  defp normalise_table(other), do: other

  # The client sends "create"/"update"/"delete"; we store "insert"/"update"/"delete".
  defp normalise_action("create"), do: "insert"
  defp normalise_action(other), do: other
end
