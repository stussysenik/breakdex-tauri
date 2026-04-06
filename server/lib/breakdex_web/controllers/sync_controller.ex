defmodule BreakdexWeb.SyncController do
  @moduledoc """
  API controller for bi-directional sync between the Tauri client and the server.

  ## Endpoints

  - `POST /api/sync/push` — Receive a batch of changes from the client.
  - `GET  /api/sync/pull?since=<iso_timestamp>` — Return changes since the given timestamp.
  """
  use BreakdexWeb, :controller

  @doc """
  Receive changes from the client.

  Expects a JSON body:

      {
        "changes": [
          {
            "entity_type": "move" | "card" | "review",
            "entity_id": "<uuid>",
            "action": "create" | "update" | "delete",
            "data": { ... },
            "timestamp": "<iso8601>"
          }
        ],
        "client_id": "<uuid>"
      }

  Returns `{ok: true, applied: <count>}` on success.
  """
  def push(conn, params) do
    changes = Map.get(params, "changes", [])
    client_id = Map.get(params, "client_id")

    case Breakdex.Sync.apply_changes(changes, client_id) do
      {:ok, count} ->
        json(conn, %{ok: true, applied: count})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{ok: false, error: to_string(reason)})
    end
  end

  @doc """
  Return all changes since the given timestamp.

  Query params:
  - `since` — ISO 8601 timestamp (required)

  Returns:

      {
        "changes": [...],
        "server_time": "<iso8601>"
      }
  """
  def pull(conn, params) do
    since_str = Map.get(params, "since", "1970-01-01T00:00:00Z")

    case DateTime.from_iso8601(since_str) do
      {:ok, since, _offset} ->
        changes = Breakdex.Sync.changes_since(since)
        server_time = DateTime.utc_now() |> DateTime.to_iso8601()

        json(conn, %{changes: changes, server_time: server_time})

      {:error, _reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{ok: false, error: "Invalid 'since' timestamp. Use ISO 8601 format."})
    end
  end
end
