defmodule Budgetron.Transactions do
  import Ecto.Query, warn: false
  alias Budgetron.Repo
  alias Budgetron.Transactions.Transaction

  @doc """
  Gets a transaction by ID.
  """
  def get_transaction!(id), do: Repo.get!(Transaction, id)

  @doc """
  Lists all transactions.
  """
  def list_transactions do
    Transaction
    |> join(:left, [t], l in assoc(t, :location))
    |> join(:left, [t], c in assoc(t, :category))
    |> select([t, l, c], {t, l, c})
    |> order_by([t], t.date)
    |> Repo.all()
  end

  @per_page 50

  @doc """
  Lists a page of transactions (most recent first), with location and category preloaded.
  """
  def list_transactions_page(page \\ 1, per_page \\ @per_page) do
    page = max(page, 1)

    Transaction
    |> order_by([t], desc: t.date, desc: t.id)
    |> offset(^((page - 1) * per_page))
    |> limit(^per_page)
    |> Repo.all()
    |> Repo.preload([:location, :category])
  end

  def count_transactions, do: Repo.aggregate(Transaction, :count)

  @doc """
  Returns %{spend: Decimal.t(), income: Decimal.t()} for the current month.

  Transactions whose category is named "income" (case-insensitive) count as
  income; everything else counts as spend.
  """
  def monthly_spend_income(today \\ Date.utc_today()) do
    month_start =
      today |> Date.beginning_of_month() |> DateTime.new!(~T[00:00:00]) |> DateTime.to_unix()

    month_end = today |> Date.end_of_month() |> DateTime.new!(~T[23:59:59]) |> DateTime.to_unix()

    base =
      Transaction
      |> join(:left, [t], c in assoc(t, :category))
      |> where([t], t.date >= ^month_start and t.date <= ^month_end)

    spend =
      base
      |> where([t, c], is_nil(c.name) or fragment("lower(?)", c.name) != "income")
      |> select([t], sum(t.amount))
      |> Repo.one() || Decimal.new(0)

    income =
      base
      |> where([t, c], fragment("lower(?)", c.name) == "income")
      |> select([t], sum(t.amount))
      |> Repo.one() || Decimal.new(0)

    %{spend: spend, income: income}
  end

  @doc """
  Creates a transaction.
  """
  def create_transaction(attrs \\ %{}, import_id \\ nil) do
    %Transaction{}
    |> Transaction.changeset(attrs)
    |> Ecto.Changeset.put_change(:import_id, import_id)
    |> Repo.insert()
  end

  @doc """
  Lists all transactions belonging to an import, with locations preloaded.
  """
  def list_transactions_for_import(import_id) do
    Transaction
    |> where([t], t.import_id == ^import_id)
    |> order_by([t], t.date)
    |> Repo.all()
    |> Repo.preload(:location)
  end

  @doc """
  Gets the most recently created transaction for an import, with location preloaded.
  """
  def last_transaction_for_import(import_id) do
    Transaction
    |> where([t], t.import_id == ^import_id)
    |> order_by([t], desc: t.id)
    |> limit(1)
    |> Repo.one()
    |> Repo.preload(:location)
  end

  @doc """
  Creates multiple transactions.
  """
  def create_transactions(transactions) do
    Repo.transaction(fn ->
      Enum.map(transactions, &create_transaction/1)
    end)
  end

  @doc """
  Updates a transaction.
  """
  def update_transaction(%Transaction{} = transaction, attrs) do
    transaction
    |> Transaction.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a transaction.
  """
  def delete_transaction(%Transaction{} = transaction) do
    Repo.delete(transaction)
  end
end
