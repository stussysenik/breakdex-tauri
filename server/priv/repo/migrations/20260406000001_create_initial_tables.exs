defmodule Breakdex.Repo.Migrations.CreateInitialTables do
  use Ecto.Migration

  def change do
    # ── moves ──────────────────────────────────────────────────────────
    create table(:moves, primary_key: false) do
      add :id, :binary_id, primary_key: true, default: fragment("gen_random_uuid()")
      add :name, :text, null: false
      add :category, :text, null: false, default: "other"
      add :video_url, :text
      add :notes, :text
      add :deleted_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    # ── fsrs_cards ─────────────────────────────────────────────────────
    create table(:fsrs_cards, primary_key: false) do
      add :entity_id, references(:moves, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :due, :utc_datetime, null: false, default: fragment("now()")
      add :stability, :float, null: false, default: 0
      add :difficulty, :float, null: false, default: 0
      add :elapsed_days, :integer, null: false, default: 0
      add :scheduled_days, :integer, null: false, default: 0
      add :reps, :integer, null: false, default: 0
      add :lapses, :integer, null: false, default: 0
      add :state, :integer, null: false, default: 0
      add :last_review, :utc_datetime
    end

    # ── reviews ────────────────────────────────────────────────────────
    create table(:reviews, primary_key: false) do
      add :id, :binary_id, primary_key: true, default: fragment("gen_random_uuid()")
      add :move_id, references(:moves, type: :binary_id, on_delete: :delete_all), null: false
      add :rating, :integer, null: false
      add :reviewed_at, :utc_datetime, null: false, default: fragment("now()")
    end

    create index(:reviews, [:move_id])

    # ── sync_log ───────────────────────────────────────────────────────
    create table(:sync_log) do
      add :entity_id, :binary_id, null: false
      add :entity_table, :text, null: false
      add :action, :text, null: false
      add :payload, :map
      add :client_id, :text, null: false
      add :server_seq, :bigint
      add :inserted_at, :utc_datetime, null: false, default: fragment("now()")
    end

    create index(:sync_log, [:entity_id])
    create index(:sync_log, [:client_id])
  end
end
