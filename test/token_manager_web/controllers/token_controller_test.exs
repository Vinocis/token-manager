defmodule TokenManagerWeb.TokenControllerTest do
  use TokenManagerWeb.ConnCase, async: false

  alias TokenManager.Repo
  alias TokenManager.Tokens
  alias TokenManager.Tokens.TokenAllocation
  alias TokenManager.Users.User
  alias TokenManager.Workers.TokenWorker

  setup do
    start_supervised!(TokenWorker)
    :ok
  end

  describe "POST /api/tokens/acquire" do
    test "acquires a token and returns token_id and user_id", %{conn: conn} do
      user_id = Ecto.UUID.generate()

      conn = post(conn, "/api/tokens/acquire", %{user_id: user_id})

      assert %{"token_id" => _, "user_id" => ^user_id} = json_response(conn, 201)
    end

    test "returns bad_request when user_id is missing", %{conn: conn} do
      conn = post(conn, "/api/tokens/acquire", %{})

      assert %{"error" => "user_id is required"} = json_response(conn, 400)
    end

    test "returns service_unavailable when no tokens are available", %{conn: conn} do
      Repo.update_all(Tokens.Token, set: [status: :allocated])

      conn = post(conn, "/api/tokens/acquire", %{user_id: Ecto.UUID.generate()})

      assert %{"error" => "failed to allocate token"} = json_response(conn, 503)
    end
  end

  describe "GET /api/tokens" do
    test "returns all 100 tokens", %{conn: conn} do
      conn = get(conn, "/api/tokens")

      assert %{"tokens" => tokens} = json_response(conn, 200)
      assert length(tokens) == 100
    end

    test "returns tokens with id and status fields", %{conn: conn} do
      conn = get(conn, "/api/tokens")

      assert %{"tokens" => [token | _]} = json_response(conn, 200)
      assert Map.has_key?(token, "id")
      assert Map.has_key?(token, "status")
    end
  end

  describe "GET /api/tokens/:id" do
    test "returns token with active user when token is in use", %{conn: conn} do
      user_id = Ecto.UUID.generate()
      {:ok, %{updated_token: token}} = TokenWorker.acquire(user_id)

      conn = get(conn, "/api/tokens/#{token.id}")

      assert %{
               "token" => %{"status" => "allocated"},
               "user" => %{"user_id" => ^user_id}
             } = json_response(conn, 200)
    end

    test "returns token with history when token is available", %{conn: conn} do
      user_id = Ecto.UUID.generate()
      {:ok, %{updated_token: token}} = TokenWorker.acquire(user_id)
      TokenWorker.release(token.id)

      conn = get(conn, "/api/tokens/#{token.id}")

      assert %{
               "token" => %{"status" => "available"},
               "history" => history
             } = json_response(conn, 200)

      assert length(history) == 1
    end

    test "returns not_found when token does not exist", %{conn: conn} do
      conn = get(conn, "/api/tokens/#{Ecto.UUID.generate()}")

      assert %{"error" => "not found"} = json_response(conn, 404)
    end
  end

  describe "GET /api/tokens/:id/allocations" do
    test "returns all allocations for a token", %{conn: conn} do
      [token | _] = Tokens.list_tokens()
      user = TokenManager.Repo.insert!(%User{id: Ecto.UUID.generate()})

      insert_allocation(user.id, token.id)
      insert_allocation(user.id, token.id)

      conn = get(conn, "/api/tokens/#{token.id}/allocations")

      assert %{"allocations" => allocations} = json_response(conn, 200)
      assert length(allocations) == 2
    end

    test "returns empty list when token has no allocations", %{conn: conn} do
      token = Tokens.list_tokens() |> hd()

      conn = get(conn, "/api/tokens/#{token.id}/allocations")

      assert %{"allocations" => []} = json_response(conn, 200)
    end

    test "returns not_found when token does not exist", %{conn: conn} do
      conn = get(conn, "/api/tokens/#{Ecto.UUID.generate()}")

      assert %{"error" => "not found"} = json_response(conn, 404)
    end
  end

  describe "PATCH /api/tokens/deallocate" do
    test "deallocates all active tokens and returns 200", %{conn: conn} do
      Enum.each(1..5, fn _ -> TokenWorker.acquire(Ecto.UUID.generate()) end)

      conn = patch(conn, "/api/tokens/deallocate")

      assert response(conn, 204)
      assert Tokens.active_tokens_count() == 0
    end

    test "returns 200 when no tokens are allocated", %{conn: conn} do
      conn = patch(conn, "/api/tokens/deallocate")

      assert response(conn, 204)
    end
  end

  defp insert_allocation(user_id, token_id) do
    %TokenAllocation{}
    |> TokenAllocation.changeset(%{
      token_id: token_id,
      user_id: user_id
    })
    |> Repo.insert!()
  end
end
