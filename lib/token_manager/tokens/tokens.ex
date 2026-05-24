defmodule TokenManager.Tokens do
  alias TokenManager.Tokens.{Token, TokenAllocation}
  alias TokenManager.Users.User
  alias TokenManager.Repo
  import Ecto.Query

  # Public API

  ## Tokens

  def list_tokens do
    Repo.all(Token)
  end

  def get_token(token_id) do
    case Repo.get(Token, token_id) do
      nil -> {:error, :not_found}
      token -> {:ok, token}
    end
  end

  def acquire_token(user_id) do
    Ecto.Multi.new()
    |> Ecto.Multi.run(:user, fn repo, _ -> fetch_or_create_user(repo, user_id) end)
    |> Ecto.Multi.run(:maybe_release_oldest, fn repo, _ -> maybe_release_oldest(repo) end)
    |> Ecto.Multi.run(:token, fn repo, _ -> fetch_available_token(repo) end)
    |> Ecto.Multi.run(:update_token, fn repo, %{token: token} ->
      mark_token_in_use(repo, token)
    end)
    |> Ecto.Multi.run(:allocation, fn repo, %{token: token} ->
      create_allocation(repo, token, user_id)
    end)
    |> Repo.transact()
  end

  def release_token(token_id) do
    now = DateTime.utc_now()

    Ecto.Multi.new()
    |> Ecto.Multi.run(:allocation, fn repo, _ -> fetch_active_allocation(repo, token_id) end)
    |> Ecto.Multi.run(:release_allocation, fn repo, %{allocation: allocation} ->
      allocation
      |> TokenAllocation.changeset(%{released_at: now})
      |> repo.update()
    end)
    |> Ecto.Multi.run(:free_token, fn repo, %{allocation: allocation} ->
      allocation.token
      |> Token.changeset(%{status: :available})
      |> repo.update()
    end)
    |> Repo.transact()
  end

  def clear_active_tokens do
    now = DateTime.utc_now()

    Ecto.Multi.new()
    |> Ecto.Multi.update_all(
      :release_allocations,
      from(a in TokenAllocation, where: is_nil(a.released_at)),
      set: [released_at: now]
    )
    |> Ecto.Multi.update_all(
      :free_tokens,
      from(t in Token, where: t.status == :in_use),
      set: [status: :available]
    )
    |> Repo.transact()
  end

  ## Token Allocations

  def list_token_allocations(token_id) do
    from(a in TokenAllocation,
      where: a.token_id == ^token_id,
      preload: [:user],
      order_by: [desc: a.started_at]
    )
    |> Repo.all()
  end

  ## Private Helpers

  defp fetch_or_create_user(repo, user_id) do
    case repo.get(User, user_id) do
      nil -> repo.insert(%User{id: user_id})
      user -> {:ok, user}
    end
  end

  defp maybe_release_oldest(repo) do
    query = from(t in Token, where: t.status == :in_use, select: count(t.id))
    active_count = repo.one(query)

    case active_count do
      count when count < 100 ->
        {:ok, :has_capacity}

      _ ->
        fetch_oldest_active_allocation(repo)
    end
  end

  defp release_oldest(repo, allocation) do
    now = DateTime.utc_now()
    released_allocation = TokenAllocation.changeset(allocation, %{released_at: now})
    available_token = Token.changeset(allocation.token, %{status: :available})

    with {:ok, _} <- repo.update(released_allocation),
         {:ok, _} <- repo.update(available_token) do
      {:ok, :token_released}
    end
  end

  defp fetch_available_token(repo) do
    case from(t in Token, where: t.status == :available, limit: 1)
         |> repo.one() do
      nil -> {:error, :no_tokens_available}
      token -> {:ok, token}
    end
  end

  defp fetch_active_allocation(repo, token_id) do
    case repo.get_by(TokenAllocation, token_id: token_id, released_at: nil) do
      nil -> {:error, :allocation_not_found}
      allocation -> {:ok, allocation}
    end
  end

  defp mark_token_in_use(repo, token) do
    token
    |> Token.changeset(%{status: :in_use})
    |> repo.update()
  end

  defp create_allocation(repo, token, user_id) do
    %TokenAllocation{}
    |> TokenAllocation.changeset(%{token_id: token.id, user_id: user_id})
    |> repo.insert()
  end

  defp fetch_oldest_active_allocation(repo) do
    query =
      from(a in TokenAllocation,
        where: is_nil(a.released_at),
        order_by: [asc: a.started_at],
        limit: 1,
        preload: [:token]
      )

    case repo.one(query) do
      nil -> {:error, :no_tokens_avaiable}
      allocation -> release_oldest(repo, allocation)
    end
  end
end
