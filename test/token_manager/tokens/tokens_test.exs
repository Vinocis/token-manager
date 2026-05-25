defmodule TokenManager.TokensTest do
  use TokenManager.DataCase, async: true

  alias TokenManager.Tokens
  alias TokenManager.Tokens.{Token, TokenAllocation}
  alias TokenManager.Users.User

  describe "list_tokens/0" do
    test "returns all 100 tokens" do
      tokens = Tokens.list_tokens()
      assert length(tokens) == 100
    end

    test "all tokens start as available" do
      tokens = Tokens.list_tokens()
      assert Enum.all?(tokens, &(&1.status == :available))
    end
  end

  describe "get_token/1" do
    test "returns token when it exists" do
      token = Tokens.list_tokens() |> hd()
      assert {:ok, found} = Tokens.get_token(token.id)
      assert found.id == token.id
    end

    test "returns error when token does not exist" do
      assert {:error, :not_found} = Tokens.get_token(Ecto.UUID.generate())
    end
  end

  describe "acquire_token/1" do
    test "allocates an available token to a user" do
      user_id = Ecto.UUID.generate()

      assert {:ok, %{updated_token: token, allocation: allocation}} =
               Tokens.acquire_token(user_id)

      assert token.status == :allocated
      assert allocation.user_id == user_id
      assert allocation.released_at == nil
    end

    test "creates user if it does not exist" do
      user_id = Ecto.UUID.generate()
      assert {:ok, %{user: user}} = Tokens.acquire_token(user_id)
      assert user.id == user_id
    end

    test "reuses existing user" do
      user_id = Ecto.UUID.generate()
      Tokens.acquire_token(user_id)
      assert {:ok, %{user: user}} = Tokens.acquire_token(user_id)
      assert user.id == user_id
    end

    test "returns error when no tokens are available" do
      Repo.update_all(Token, set: [status: :allocated])
      user_id = Ecto.UUID.generate()
      assert {:error, :token, :no_tokens_available, _} = Tokens.acquire_token(user_id)
    end
  end

  describe "release_token/1" do
    test "releases an active token" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = Tokens.acquire_token(user_id)

      assert {:ok, _} = Tokens.release_token(token.id)

      {:ok, updated_token} = Tokens.get_token(token.id)
      assert updated_token.status == :available
    end

    test "populates released_at on allocation" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = Tokens.acquire_token(user_id)

      Tokens.release_token(token.id)

      allocation =
        TokenManager.Repo.get_by(TokenAllocation, token_id: token.id)

      assert allocation.released_at != nil
    end

    test "returns error when token has no active allocation" do
      token = Tokens.list_tokens() |> hd()
      assert {:error, :allocation, :allocation_not_found, %{}} = Tokens.release_token(token.id)
    end
  end

  describe "active_tokens_count/0" do
    test "returns 0 when no tokens are active" do
      assert Tokens.active_tokens_count() == 0
    end

    test "returns correct count after acquisitions" do
      Enum.each(1..5, fn _ -> Tokens.acquire_token(Ecto.UUID.generate()) end)
      assert Tokens.active_tokens_count() == 5
    end
  end

  describe "oldest_active_token/0" do
    test "returns nil when no tokens are active" do
      assert Tokens.oldest_active_token() == nil
    end

    test "returns the oldest active allocation" do
      {:ok, %{token: first_token}} = Tokens.acquire_token(Ecto.UUID.generate())
      {:ok, %{token: _second_token}} = Tokens.acquire_token(Ecto.UUID.generate())

      oldest = Tokens.oldest_active_token()
      assert oldest.token_id == first_token.id
    end
  end

  describe "clear_active_tokens/0" do
    test "releases all active tokens" do
      Enum.each(1..5, fn _ -> Tokens.acquire_token(Ecto.UUID.generate()) end)

      assert {:ok, _} = Tokens.clear_active_tokens()
      assert Tokens.active_tokens_count() == 0
    end

    test "populates released_at on all active allocations" do
      Enum.each(1..5, fn _ -> Tokens.acquire_token(Ecto.UUID.generate()) end)
      Tokens.clear_active_tokens()

      active_allocations =
        TokenManager.Repo.all(Ecto.Query.from(a in TokenAllocation, where: is_nil(a.released_at)))

      assert active_allocations == []
    end
  end

  describe "list_token_allocations/1" do
    test "returns all allocations for a token" do
      user = TokenManager.Repo.insert!(%User{id: Ecto.UUID.generate()})
      [token | _] = Tokens.list_tokens()

      insert_allocation(user.id, token.id)

      allocations = Tokens.list_token_allocations(token.id)
      assert length(allocations) == 1
    end

    test "returns allocations ordered by started_at desc" do
      token = Tokens.list_tokens() |> hd()
      user1 = TokenManager.Repo.insert!(%User{id: Ecto.UUID.generate()})
      user2 = TokenManager.Repo.insert!(%User{id: Ecto.UUID.generate()})

      insert_allocation(user1.id, token.id)
      insert_allocation(user2.id, token.id)

      [first | _] = Tokens.list_token_allocations(token.id)
      assert first.user_id == user1.id
    end

    test "returns empty list when token has no allocations" do
      token = Tokens.list_tokens() |> hd()
      assert Tokens.list_token_allocations(token.id) == []
    end
  end

  # Private Helpers

  defp insert_allocation(user_id, token_id) do
    %TokenAllocation{}
    |> TokenAllocation.changeset(%{
      token_id: token_id,
      user_id: user_id
    })
    |> TokenManager.Repo.insert!()
  end
end
