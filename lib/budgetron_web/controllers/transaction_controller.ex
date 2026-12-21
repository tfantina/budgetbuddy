defmodule BudgetronWeb.TransactionController do
  use BudgetronWeb, :controller

  alias Budgetron.Categories
  alias Budgetron.Imports.Importer
  alias Budgetron.Locations
  alias Budgetron.Repo
  alias Budgetron.Transactions

  @per_page 50

  @doc """
  Lists all transactions in a paginated table.
  """
  def index(conn, params) do
    page = max(String.to_integer(params["page"] || "1"), 1)
    transactions = Transactions.list_transactions_page(page, @per_page)
    total = Transactions.count_transactions()
    monthly = Transactions.monthly_spend_income()

    conn
    |> assign(:transactions, transactions)
    |> assign(:page, page)
    |> assign(:total_pages, max(ceil(total / @per_page), 1))
    |> assign(:monthly, monthly)
    |> render(:index)
  end

  @doc """
  Shows a single transaction with an edit form.
  """
  def show(conn, %{"id" => id}) do
    transaction = Transactions.get_transaction!(id) |> Repo.preload([:location, :category])

    conn
    |> assign(:transaction, transaction)
    |> assign(:locations, Locations.list_locations())
    |> assign(:categories, Categories.list_categories())
    |> render(:show)
  end

  @doc """
  Updates a transaction's date, location, category, and memo.
  """
  def update(conn, %{"id" => id, "transaction" => params}) do
    transaction = Transactions.get_transaction!(id)

    attrs = %{
      date: Importer.parse_date(params["date"] || ""),
      memo: params["memo"],
      location_id: to_integer(params["location_id"]),
      category_id: resolve_category_id(params)
    }

    case Transactions.update_transaction(transaction, attrs) do
      {:ok, _transaction} ->
        conn
        |> put_flash(:info, "Transaction updated")
        |> redirect(to: ~p"/transactions")

      {:error, _changeset} ->
        conn
        |> put_flash(:error, "Could not update transaction")
        |> redirect(to: ~p"/transactions/#{id}")
    end
  end

  defp to_integer(value) when is_integer(value), do: value
  defp to_integer(value) when is_binary(value), do: String.to_integer(value)

  defp resolve_category_id(params) do
    case String.trim(params["new_category"] || "") do
      "" ->
        if(params["category_id"] in [nil, ""], do: nil, else: to_integer(params["category_id"]))

      name ->
        case Categories.create_category(%{name: name}) do
          {:ok, category} ->
            category.id

          {:error, _} ->
            if(params["category_id"] in [nil, ""],
              do: nil,
              else: to_integer(params["category_id"])
            )
        end
    end
  end
end
