defmodule TokenManager.Tokens.Token do
  use Ecto.Schema

  import Ecto.Changeset

  @statuses [
    :available,
    :allocated
  ]

  @required_fields [
    :status
  ]

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "tokens" do
    field :status, Ecto.Enum, values: @statuses, default: :available
    has_many :allocations, TokenManager.Tokens.TokenAllocation

    timestamps()
  end

  def changeset(%__MODULE__{} = token, attrs) do
    token
    |> cast(attrs, @required_fields)
    |> validate_required(@required_fields)
  end
end
