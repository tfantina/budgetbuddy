defmodule Budgetron.Imports do
  @moduledoc """
  Context for handling CSV imports.
  """

  import Ecto.Query, warn: false
  alias Budgetron.Repo
  alias Budgetron.Imports.{Import, ImportConfig, Importer}

  @doc """
  Creates an import record holding the raw CSV.
  """
  def create_import(attrs) do
    %Import{}
    |> Import.changeset(attrs)
    |> Repo.insert()
  end

  def get_import(id), do: Repo.get(Import, id)

  def get_import!(id), do: Repo.get!(Import, id)

  def update_import(%Import{} = import, attrs) do
    import
    |> Import.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Lists all saved column mapping configs, ordered by name.
  """
  def list_import_configs do
    ImportConfig
    |> order_by([c], c.name)
    |> Repo.all()
  end

  def get_import_config!(id), do: Repo.get!(ImportConfig, id)

  @doc """
  Saves a named column mapping config for reuse on future imports.
  """
  def create_import_config(attrs) do
    %ImportConfig{}
    |> ImportConfig.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Processes a CSV import with the given column mapping, tagging created
  transactions with the import id.

  column_mapping is a map like:
  %{
    "amount" => "Amount",
    "date" => "Date",
    "location" => "Description",
    "memo" => "Memo"
  }

  Returns {:ok, transactions} or {:error, reason}.
  """
  def process_import(csv_content, column_mapping, import_id) do
    Importer.import(csv_content, column_mapping, import_id)
  rescue
    e -> {:error, Exception.message(e)}
  catch
    :exit, reason -> {:error, inspect(reason)}
  end
end
