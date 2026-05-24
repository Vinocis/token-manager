defmodule TokenManager.Users do
  alias TokenManager.Users.User
  alias TokenManager.Repo

  def get(user_id) do
    case Repo.get(User, user_id) do
      nil -> {:error, :not_found}
      user -> {:ok, user}
    end
  end

  def create(user_id) do
    %User{id: user_id}
    |> User.changeset(%{})
    |> Repo.insert()
  end
end
