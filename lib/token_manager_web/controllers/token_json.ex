defmodule TokenManagerWeb.TokenJSON do
  def acquire(%{token: token, allocation: allocation}) do
    %{token_id: token.id, user_id: allocation.user_id}
  end

  def index(%{tokens: tokens}) do
    %{tokens: Enum.map(tokens, &format_token/1)}
  end

  def show(%{token: token, allocation: allocations}) when is_list(allocations) do
    %{token: format_token(token), history: Enum.map(allocations, &format_allocation/1)}
  end

  def show(%{token: token, allocation: allocation}) do
    %{token: format_token(token), user: %{user_id: allocation.user_id}}
  end

  def allocations(%{allocations: allocations}) do
    %{allocations: Enum.map(allocations, &format_allocation/1)}
  end

  defp format_token(token) do
    %{id: token.id, status: token.status}
  end

  defp format_allocation(allocation) do
    %{
      user_id: allocation.user_id,
      started_at: allocation.started_at,
      released_at: allocation.released_at
    }
  end
end
