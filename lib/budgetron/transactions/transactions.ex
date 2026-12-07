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
