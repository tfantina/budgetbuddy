defmodule BudgetronWeb.ImportControllerTest do
  use BudgetronWeb.ConnCase, async: false

  alias Budgetron.Imports

  describe "POST /imports/process" do
    test "applies a saved config's mapping to the import", %{conn: conn} do
      {:ok, import} =
        Imports.create_import(%{filename: "a.csv", filesize: 1, csv_content: "Date,Amount\n"})

      {:ok, config} =
        Imports.create_import_config(%{
          "name" => "savings",
          "column_mapping" => %{"amount" => "Amount"}
        })

      conn =
        conn
        |> init_test_session(%{import_id: import.id})
        |> post(~p"/imports/process", %{"config_id" => config.id})

      assert redirected_to(conn) == ~p"/imports/review"
      assert Imports.get_import!(import.id).column_mapping == %{"amount" => "Amount"}
    end

    test "manual mapping with a name saves a new config", %{conn: conn} do
      {:ok, import} =
        Imports.create_import(%{filename: "a.csv", filesize: 1, csv_content: "Date,Amount\n"})

      conn =
        conn
        |> init_test_session(%{import_id: import.id})
        |> post(~p"/imports/process", %{
          "column_mapping" => %{"Amount" => "amount", "Date" => "date"},
          "config_name" => "credit card"
        })

      assert redirected_to(conn) == ~p"/imports/review"
      assert [%{name: "credit card"}] = Imports.list_import_configs()

      assert Imports.get_import!(import.id).column_mapping == %{
               "amount" => "Amount",
               "date" => "Date"
             }
    end
  end
end
