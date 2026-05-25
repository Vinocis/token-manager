defmodule TokenManagerWeb.FallbackController do
  use TokenManagerWeb, :controller

  def call(conn, {:error, :not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "not found"})
  end

  def call(conn, {:error, :token, :no_tokens_available, _}) do
    conn
    |> put_status(:service_unavailable)
    |> json(%{error: "failed to allocate token"})
  end

  def call(conn, {:error, :allocation_not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "no active allocation found for this token"})
  end

  def call(conn, _) do
    conn
    |> put_status(:internal_server_error)
    |> json(%{error: "unexpected error"})
  end
end
