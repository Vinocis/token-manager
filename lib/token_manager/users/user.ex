defmodule TokenManager.Users.User do
  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "users" do
    has_many :token_allocations, TokenManager.Tokens.TokenAllocation

    timestamps(updated_at: false)
  end

  def changeset(%__MODULE__{} = user, attrs) do
    cast(user, attrs, [])
  end
end
