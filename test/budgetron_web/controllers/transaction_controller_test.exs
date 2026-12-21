defmodule BudgetronWeb.TransactionControllerTest do
  use BudgetronWeb.ConnCase, async: false

  alias Budgetron.Locations
  alias Budgetron.Transactions

  test "GET /transactions renders the table with monthly totals", %{conn: conn} do
    {:ok, location} = Locations.create_location(%{name: "COFFEE SHOP"})

    {:ok, _} =
      Transactions.create_transaction(%{
        amount: Decimal.new("10.00"),
        date: Date.utc_today() |> DateTime.new!(~T[12:00:00]) |> DateTime.to_unix(),
        memo: "latte",
        location_id: location.id
      })

    conn = get(conn, ~p"/transactions")

    assert html_response(conn, 200) =~ "Transactions"
    assert html_response(conn, 200) =~ "Current monthly spend"
    assert html_response(conn, 200) =~ "Current monthly income"
    assert html_response(conn, 200) =~ "COFFEE SHOP"
    assert html_response(conn, 200) =~ "$10.00"
  end

  test "GET /transactions?page=2 renders the second page", %{conn: conn} do
    conn = get(conn, ~p"/transactions?page=2")
    assert html_response(conn, 200) =~ "Page 2 of 1"
  end

  describe "GET /transactions/:id" do
    test "renders the edit form with current values", %{conn: conn} do
      transaction = create_transaction(%{memo: "latte"})

      conn = get(conn, ~p"/transactions/#{transaction.id}")
      html = html_response(conn, 200)

      assert html =~ "transaction[date]"
      assert html =~ "transaction[location_id]"
      assert html =~ "transaction[category_id]"
      assert html =~ "latte"
    end
  end

  describe "POST /transactions/:id" do
    test "updates date, location, category, and memo", %{conn: conn} do
      transaction = create_transaction(%{})
      {:ok, other_location} = Locations.create_location(%{name: "OTHER SHOP"})
      {:ok, category} = Budgetron.Categories.create_category(%{name: "food"})

      conn =
        post(conn, ~p"/transactions/#{transaction.id}", %{
          "transaction" => %{
            "date" => "2026-03-15",
            "location_id" => other_location.id,
            "category_id" => category.id,
            "memo" => "updated memo"
          }
        })

      assert redirected_to(conn) == ~p"/transactions"

      updated =
        Transactions.get_transaction!(transaction.id)
        |> Budgetron.Repo.preload([:location, :category])

      assert updated.memo == "updated memo"
      assert updated.location_id == other_location.id
      assert updated.category_id == category.id
      assert updated.date == DateTime.new!(~D[2026-03-15], ~T[00:00:00]) |> DateTime.to_unix()
    end

    test "creates a new category on the fly when new_category is given", %{conn: conn} do
      transaction = create_transaction(%{})

      conn =
        post(conn, ~p"/transactions/#{transaction.id}", %{
          "transaction" => %{
            "date" => "2026-03-15",
            "location_id" => transaction.location_id,
            "category_id" => "",
            "new_category" => "dining out",
            "memo" => "m"
          }
        })

      assert redirected_to(conn) == ~p"/transactions"
      category = Budgetron.Categories.get_category_by_name("dining out")
      assert category
      assert Transactions.get_transaction!(transaction.id).category_id == category.id
    end
  end

  defp create_transaction(attrs) do
    {:ok, location} = Locations.create_location(%{name: attrs[:location] || "COFFEE SHOP"})

    {:ok, transaction} =
      Transactions.create_transaction(%{
        amount: Decimal.new("10.00"),
        date: Date.utc_today() |> DateTime.new!(~T[12:00:00]) |> DateTime.to_unix(),
        memo: attrs[:memo],
        location_id: location.id
      })

    transaction
  end
end
