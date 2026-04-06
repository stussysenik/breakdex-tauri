defmodule BreakdexWeb.ExportController do
  @moduledoc """
  API controller for data export.

  ## Endpoints

  - `GET /api/export/json` — Full data dump as JSON (moves, cards, reviews).
  - `GET /api/export/csv`  — Reviews exported as CSV.
  """
  use BreakdexWeb, :controller

  @doc """
  Export the complete dataset as JSON.

  Returns:

      {
        "exported_at": "<iso8601>",
        "moves": [...],
        "cards": [...],
        "reviews": [...]
      }
  """
  def json_export(conn, _params) do
    data = Breakdex.Export.full_dump()
    exported_at = DateTime.utc_now() |> DateTime.to_iso8601()

    json(conn, Map.put(data, :exported_at, exported_at))
  end

  @doc """
  Export reviews as a CSV file.

  Downloads a CSV with columns: id, entity_id, rating, reviewed_at.
  """
  def csv_export(conn, _params) do
    csv_data = Breakdex.Export.reviews_csv()

    conn
    |> put_resp_content_type("text/csv")
    |> put_resp_header("content-disposition", "attachment; filename=\"breakdex-reviews.csv\"")
    |> send_resp(200, csv_data)
  end
end
