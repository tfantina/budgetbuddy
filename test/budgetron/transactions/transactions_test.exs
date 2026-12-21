defmodule Budgetron.TransactionsTest do
  use Budgetron.DataCase, async: false

  alias Budgetron.Categories
  alias Budgetron.Locations
  alias Budgetron.Transactions

  defp create_transaction(attrs) do
    {:ok, location} =
      Locations.create_location(%{name: attrs[:location] || "STORE-#{System.unique_integer()}"})

    {:ok, transaction} =
      Transactions.create_transaction(%{
        amount: attrs[:amount],
        date: attrs[:date],
        memo: attrs[:memo],
        location_id: location.id,
        category_id: attrs[:category_id]
      })

    transaction
  end

  defp unix(year, month, day),
    do: DateTime.new!(Date.new!(year, month, day), ~T[12:00:00]) |> DateTime.to_unix()

  describe "list_transactions_page/2" do
    test "returns at most 50 per page, most recent first" do
      base = unix(2026, 1, 1)

      for i <- 1..60 do
        create_transaction(%{amount: Decimal.new(i), date: base + i * 86_400, memo: "t#{i}"})
      end

      page1 = Transactions.list_transactions_page(1)
      assert length(page1) == 50
      assert hd(page1).memo == "t60"

      page2 = Transactions.list_transactions_page(2)
      assert length(page2) == 10
      assert Transactions.count_transactions() == 60
    end

    test "preloads location and category" do
      {:ok, category} = Categories.create_category(%{name: "food"})

      create_transaction(%{
        amount: Decimal.new(5),
        date: unix(2026, 1, 1),
        category_id: category.id,
        location: "SHOP"
      })

      assert [%{location: %{name: "SHOP"}, category: %{name: "food"}}] =
               Transactions.list_transactions_page(1)
    end
  end

  describe "monthly_spend_income/0" do
    test "splits current month amounts into spend and income by category" do
      {:ok, income} = Categories.create_category(%{name: "Income"})
      today = Date.utc_today()

      create_transaction(%{amount: Decimal.new("100"), date: unix(today.year, today.month, 1)})

      create_transaction(%{
        amount: Decimal.new("2500"),
        date: unix(today.year, today.month, 2),
        category_id: income.id
      })

      create_transaction(%{amount: Decimal.new("999"), date: unix(2020, 1, 1)})

      assert %{spend: spend, income: income_sum} = Transactions.monthly_spend_income(today)
      assert Decimal.compare(spend, Decimal.new("100")) == :eq
      assert Decimal.compare(income_sum, Decimal.new("2500")) == :eq
    end
  end
end
