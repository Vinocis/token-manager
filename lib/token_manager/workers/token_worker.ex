defmodule TokenManager.Workers.TokenWorker do
  use GenServer

  alias TokenManager.Tokens

  defmodule State do
    defstruct timers: %{}
  end

  # Public API

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %State{}, name: __MODULE__)
  end

  def acquire(user_id) do
    GenServer.call(__MODULE__, {:acquire, user_id})
  end

  def release(token_id) do
    GenServer.call(__MODULE__, {:release, token_id})
  end

  def clear_active() do
    GenServer.call(__MODULE__, :clear_active)
  end

  # Server Callbacks

  @impl true
  def init(state) do
    {:ok, state}
  end

  @impl true
  def handle_call({:acquire, user_id}, _from, state) do
    state = maybe_release_oldest(state)

    case Tokens.acquire_token(user_id) do
      {:ok, %{updated_token: token}} = result ->
        timer_ref = Process.send_after(self(), {:release, token.id}, ttl())
        {:reply, result, %{state | timers: Map.put(state.timers, token.id, timer_ref)}}

      error ->
        {:reply, error, state}
    end
  end

  @impl true
  def handle_call({:release, token_id}, _from, state) do
    case Tokens.release_token(token_id) do
      {:ok, _} = result ->
        {:reply, result, cancel_and_remove(state, token_id)}

      error ->
        {:reply, error, state}
    end
  end

  @impl true
  def handle_call(:clear_active, _from, state) do
    case Tokens.clear_active_tokens() do
      {:ok, _} = result ->
        Enum.each(state.timers, fn {_token_id, timer_ref} -> Process.cancel_timer(timer_ref) end)
        {:reply, result, %{state | timers: %{}}}

      error ->
        {:reply, error, state}
    end
  end

  @impl true
  def handle_info({:release, token_id}, state) do
    Tokens.release_token(token_id)
    {:noreply, cancel_and_remove(state, token_id)}
  end

  # Private Helpers

  defp maybe_release_oldest(state) do
    case Tokens.active_tokens_count() do
      count when count < 100 ->
        state

      _ ->
        do_release_oldest(state)
    end
  end

  defp cancel_and_remove(state, token_id) do
    state.timers
    |> Map.get(token_id)
    |> case do
      nil -> :ok
      timer_ref -> Process.cancel_timer(timer_ref)
    end

    %{state | timers: Map.delete(state.timers, token_id)}
  end

  defp do_release_oldest(state) do
    case Tokens.oldest_active_token() do
      nil ->
        state

      allocation ->
        Tokens.release_token(allocation.token_id)
        cancel_and_remove(state, allocation.token_id)
    end
  end

  defp ttl do
    Application.get_env(:token_manager, __MODULE__)[:token_ttl] || :timer.minutes(2)
  end
end
