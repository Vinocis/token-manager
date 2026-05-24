defmodule TokenManager.Repo.Migrations.CreateTokensTable do
  use Ecto.Migration

  def change do
    create table(:tokens, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :status, :string, null: false, default: "available"

      timestamps()
    end
  end
end
