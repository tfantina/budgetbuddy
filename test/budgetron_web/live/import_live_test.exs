defmodule BudgetronWeb.ImportLiveTest do
  use BudgetronWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Budgetron.Categories
  alias Budgetron.Imports
  alias Budgetron.Locations
  alias Budgetron.Transactions

  defp setup_import_with_transaction do
    {:ok, import} = Imports.create_import(%{filename: "a.csv", filesize: 1, csv_content: "x"})
    {:ok, location} = Locations.create_location(%{name: "STORE"})

    {:ok, transaction} =
      Transactions.create_transaction(
        %{amount: Decimal.new("5"), date: 1_767_225_600, memo: "m", location_id: location.id},
        import.id
      )

    {import, transaction}
  end

  test "review page links to transactions and import", %{conn: conn} do
    {import, _transaction} = setup_import_with_transaction()

    {:ok, view, _html} =
      conn |> init_test_session(%{"import_id" => import.id}) |> live(~p"/imports/review/live")

    html = render(view)
    assert html =~ ~p"/transactions"
    assert html =~ ~p"/imports/new"
  end

  test "create_category creates a category and assigns it to the current transaction", %{
    conn: conn
  } do
    {import, transaction} = setup_import_with_transaction()

    {:ok, view, _html} =
      conn |> init_test_session(%{"import_id" => import.id}) |> live(~p"/imports/review/live")

    view
    |> element("form[phx-submit='create_category']")
    |> render_submit(%{"name" => "food"})

    assert Categories.get_category_by_name("food")
    assert Transactions.get_transaction!(transaction.id).category_id != nil
  end
end
