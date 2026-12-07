defmodule BudgetronWeb.ImportController do
  use BudgetronWeb, :controller

  alias Budgetron.Imports
  alias Budgetron.Imports.{CSVParser, ImportProcessor}
  alias Budgetron.Transactions

  @doc """
  Shows the CSV upload form.
  """
  def new(conn, _params) do
    render(conn, :new)
  end

  @doc """
  Handles CSV file upload and shows column mapping form.
  """
  def create(conn, %{"csv" => %Plug.Upload{path: path, filename: filename}}) do
    # Read the CSV file
    {:ok, csv_content} = File.read(path)
    filesize = File.stat!(path).size

    # Parse to get headers
    {headers, _rows} = CSVParser.parse_with_headers(csv_content)

    # Store the CSV in an import record for the next step
    {:ok, import} =
      Imports.create_import(%{filename: filename, filesize: filesize, csv_content: csv_content})

    conn
    |> put_session(:import_id, import.id)
    |> render(:column_mapping, headers: headers, import_configs: Imports.list_import_configs())
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "No CSV file uploaded")
    |> redirect(to: ~p"/imports/new")
  end

  @doc """
  Applies a saved column mapping config, or a manually submitted column
  mapping (optionally saved under a name), and kicks off the import.
  """
  def process(conn, %{"config_id" => config_id}) do
    config = Imports.get_import_config!(config_id)
    start_import(conn, config.column_mapping)
  end

  def process(conn, %{"column_mapping" => column_mapping} = params) do
    # Form sends header => field, importer expects field => header
    column_mapping = Map.new(column_mapping, fn {header, field} -> {field, header} end)

    case params do
      %{"config_name" => name} when name != "" ->
        Imports.create_import_config(%{name: name, column_mapping: column_mapping})

      _ ->
        :ok
    end

    start_import(conn, column_mapping)
  end

  defp start_import(conn, column_mapping) do
    case get_session(conn, :import_id) do
      nil ->
        conn
        |> put_flash(:error, "Import session expired, please upload your CSV again")
        |> redirect(to: ~p"/imports/new")

      import_id ->
        import = Imports.get_import!(import_id)
        {:ok, import} = Imports.update_import(import, %{column_mapping: column_mapping})

        ImportProcessor.process_async(import.id)

        conn
        |> redirect(to: ~p"/imports/review")
    end
  end

  @doc """
  Shows the tinder mode for reviewing transactions.
  """
  def review(conn, _params) do
    transactions =
      case get_session(conn, :import_id) do
        nil -> []
        import_id -> Transactions.list_transactions_for_import(import_id)
      end

    conn
    |> assign(:transactions, transactions)
    |> render(:review)
  end
end
