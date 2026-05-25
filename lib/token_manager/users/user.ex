defmodule TokenManager.Users.User do
  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "users" do
    has_many :token_allocations, TokenManager.Tokens.TokenAllocation

    timestamps()
  end

  def changeset(%__MODULE__{} = user, attrs) do
    user
    |> cast(attrs, [:id])
    |> unique_constraint(:id, name: :users_pkey)
  end
end
