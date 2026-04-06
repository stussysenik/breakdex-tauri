defmodule BreakdexWeb.Router do
  use BreakdexWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {BreakdexWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # --- LiveView pages (web client) ---

  scope "/", BreakdexWeb do
    pipe_through :browser

    live "/", ArsenalLive, :index
    live "/drill", DrillLive, :index
    live "/stats", StatsLive, :index
  end

  # --- JSON API ---

  scope "/api", BreakdexWeb do
    pipe_through :api

    post "/sync/push", SyncController, :push
    get "/sync/pull", SyncController, :pull

    get "/export/json", ExportController, :json_export
    get "/export/csv", ExportController, :csv_export
  end
end
