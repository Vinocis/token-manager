defmodule TokenManager.Workers.TokenWorkerTest do
  use TokenManager.DataCase, async: false

  alias TokenManager.Workers.TokenWorker
  alias TokenManager.Tokens

  setup do
    start_supervised!(TokenWorker)
    :ok
  end

  describe "acquire/1" do
    test "allocates a token and returns token and allocation" do
      user_id = Ecto.UUID.generate()
      assert {:ok, %{updated_token: token, allocation: allocation}} = TokenWorker.acquire(user_id)
      assert token.status == :allocated
      assert allocation.user_id == user_id
    end

    test "registers timer for acquired token" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = TokenWorker.acquire(user_id)

      state = :sys.get_state(TokenWorker)
      assert Map.has_key?(state.timers, token.id)
    end

    test "releases oldest token when limit of 100 is reached" do
      acquire_all_tokens()

      oldest_allocation = Tokens.oldest_active_token()
      user_id = Ecto.UUID.generate()

      {:ok, _} = TokenWorker.acquire(user_id)
      Process.sleep(100)

      {:ok, released_token} = Tokens.get_token(oldest_allocation.token_id)
      assert released_token.status == :available
    end

    test "cancels timer of oldest token when limit is reached" do
      acquire_all_tokens()

      oldest_allocation = Tokens.oldest_active_token()
      TokenWorker.acquire(Ecto.UUID.generate())
      Process.sleep(100)

      state = :sys.get_state(TokenWorker)
      refute Map.has_key?(state.timers, oldest_allocation.token_id)
    end

    test "auto releases token after TTL" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = TokenWorker.acquire(user_id)

      ttl = Application.get_env(:token_manager, TokenWorker)[:token_ttl]
      Process.sleep(ttl + 50)

      {:ok, released_token} = Tokens.get_token(token.id)
      assert released_token.status == :available
    end

    test "removes timer from state after TTL expires" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = TokenWorker.acquire(user_id)

      ttl = Application.get_env(:token_manager, TokenWorker)[:token_ttl]
      Process.sleep(ttl + 50)

      state = :sys.get_state(TokenWorker)
      refute Map.has_key?(state.timers, token.id)
    end
  end

  describe "release/1" do
    test "releases an active token" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = TokenWorker.acquire(user_id)

      assert {:ok, _} = TokenWorker.release(token.id)

      {:ok, released_token} = Tokens.get_token(token.id)
      assert released_token.status == :available
    end

    test "cancels timer on manual release" do
      user_id = Ecto.UUID.generate()
      {:ok, %{token: token}} = TokenWorker.acquire(user_id)

      TokenWorker.release(token.id)

      state = :sys.get_state(TokenWorker)
      refute Map.has_key?(state.timers, token.id)
    end

    test "returns error when token has no active allocation" do
      token = Tokens.list_tokens() |> hd()
      assert {:error, :allocation, :allocation_not_found, %{}} = TokenWorker.release(token.id)
    end
  end

  describe "clear_active/0" do
    test "releases all active tokens" do
      Enum.each(1..5, fn _ -> TokenWorker.acquire(Ecto.UUID.generate()) end)

      assert {:ok, _} = TokenWorker.clear_active()
      assert Tokens.active_tokens_count() == 0
    end

    test "clears all timers from state" do
      Enum.each(1..5, fn _ -> TokenWorker.acquire(Ecto.UUID.generate()) end)

      TokenWorker.clear_active()

      state = :sys.get_state(TokenWorker)
      assert state.timers == %{}
    end
  end

  # --- Helpers ---

  defp acquire_all_tokens do
    Enum.each(1..100, fn _ -> TokenWorker.acquire(Ecto.UUID.generate()) end)
  end
end
