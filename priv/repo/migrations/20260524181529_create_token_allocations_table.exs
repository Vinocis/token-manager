defmodule TokenManager.Repo.Migrations.CreateTokenAllocationsTable do
  use Ecto.Migration

  def change do
    create table(:token_allocations, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :token_id, references(:tokens, type: :uuid, on_delete: :restrict), null: false
      add :user_id, references(:users, type: :uuid, on_delete: :restrict), null: false

      add :started_at, :utc_datetime, null: false
      add :released_at, :utc_datetime
    end

    create index(:token_allocations, [:token_id])
    create index(:token_allocations, [:user_id])
    create index(:token_allocations, [:started_at], where: "released_at IS NULL")
  end
end
