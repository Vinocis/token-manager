defmodule TokenManagerWeb.TokenController do
  use TokenManagerWeb, :controller

  alias TokenManager.Workers.TokenWorker
  alias TokenManager.Tokens

  action_fallback TokenManagerWeb.FallbackController

  def acquire(conn, %{"user_id" => user_id}) do
    with {:ok, %{updated_token: token, allocation: allocation}} <- TokenWorker.acquire(user_id) do
      conn
      |> put_status(:created)
      |> render(:acquire, token: token, allocation: allocation)
    end
  end

  def acquire(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "user_id is required"})
  end

  def index(conn, _params) do
    tokens = Tokens.list_tokens()
    render(conn, :index, tokens: tokens)
  end

  def show(conn, %{"id" => id}) do
    with {:ok, token} <- Tokens.get_token(id) do
      allocation = handle_get_token_response(token)
      render(conn, :show, token: token, allocation: allocation)
    end
  end

  def allocations(conn, %{"id" => id}) do
    with {:ok, _} <- Tokens.get_token(id) do
      allocations = Tokens.list_token_allocations(id)
      render(conn, :allocations, allocations: allocations)
    end
  end

  def deallocate_tokens(conn, _params) do
    with {:ok, _} <- TokenWorker.clear_active() do
      send_resp(conn, :no_content, "")
    end
  end

  defp handle_get_token_response(token) do
    case token.status do
      :allocated ->
        Tokens.get_active_allocation(token.id)

      :available ->
        Tokens.list_token_allocations(token.id)
    end
  end
end
