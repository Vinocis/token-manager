defmodule TokenManager.Repo.Migrations.TokensSeed do
  use Ecto.Migration

  def up do
    now = DateTime.utc_now()

    tokens =
      Enum.map(1..100, fn _ ->
        %{
          id: Ecto.UUID.generate() |> Ecto.UUID.dump!(),
          status: "available",
          inserted_at: now,
          updated_at: now
        }
      end)

    TokenManager.Repo.insert_all("tokens", tokens)
  end

  def down do
    TokenManager.Repo.delete_all("tokens")
  end
end
