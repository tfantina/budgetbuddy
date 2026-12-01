defmodule Budgetron.Imports.ImportProcessor do
  @moduledoc """
  GenServer that runs pending imports in the background.
  """
  use GenServer

  alias Budgetron.Imports

  def start_link(_), do: GenServer.start_link(__MODULE__, [], name: __MODULE__)

  def process_async(import_id), do: GenServer.cast(__MODULE__, {:process, import_id})

  @impl true
  def init(_), do: {:ok, %{}}

  @impl true
  def handle_cast({:process, import_id}, state) do
    import = Imports.get_import!(import_id)
    Imports.update_import(import, %{status: "processing"})

    case Imports.process_import(import.csv_content, import.column_mapping || %{}, import_id) do
      {:ok, _transactions} ->
        Imports.update_import(import, %{status: "completed"})

      {:error, reason} ->
        Imports.update_import(import, %{status: "failed", error: to_string(reason)})
    end

    {:noreply, state}
  end
end
