defmodule TokenManager.Tokens.TokenAllocation do
  use Ecto.Schema

  import Ecto.Changeset

  @required_fields [
    :token_id,
    :user_id
  ]

  @optional_fields [
    :released_at
  ]
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "token_allocations" do
    belongs_to :token, TokenManager.Tokens.Token
    belongs_to :user, TokenManager.Users.User

    field :released_at, :utc_datetime

    timestamps(inserted_at: :started_at, updated_at: false)
  end

  def changeset(%__MODULE__{} = allocation, attrs) do
    allocation
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
  end
end
