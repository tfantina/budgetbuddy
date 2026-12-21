defmodule Budgetron.Imports.ImporterTest do
  use Budgetron.DataCase, async: false

  alias Budgetron.Imports
  alias Budgetron.Imports.Importer
  alias Budgetron.Locations
  alias Budgetron.Transactions

  @csv """
  Date,Amount,Description,Memo
  2026-01-01,10.00,COFFEE SHOP,latte
  2026-01-02,20.00,GROCERY STORE,food
  2026-01-03,30.00,COFFEE SHOP,tea
  """

  @mapping %{
    "date" => "Date",
    "amount" => "Amount",
    "location" => "Description",
    "memo" => "Memo"
  }

  defp create_import do
    {:ok, import} =
      Imports.create_import(%{
        filename: "transactions.csv",
        filesize: byte_size(@csv),
        csv_content: @csv,
        column_mapping: @mapping
      })

    import
  end

  describe "import/3" do
    test "creates a transaction per row tagged with the import id" do
      import = create_import()

      assert {:ok, transactions} = Importer.import(@csv, @mapping, import.id)

      assert length(transactions) == 3
      assert Enum.all?(transactions, &(&1.import_id == import.id))
    end

    test "re-running an import does not duplicate transactions" do
      import = create_import()

      assert {:ok, _} = Importer.import(@csv, @mapping, import.id)
      assert {:ok, transactions} = Importer.import(@csv, @mapping, import.id)

      assert transactions == []
      assert length(Transactions.list_transactions_for_import(import.id)) == 3
    end

    test "resumes after the last created transaction when interrupted" do
      import = create_import()

      {:ok, location} = Locations.create_location(%{name: "COFFEE SHOP"})

      {:ok, _first} =
        Transactions.create_transaction(
          %{
            amount: Decimal.new("10.00"),
            date: DateTime.new!(~D[2026-01-01], ~T[00:00:00]) |> DateTime.to_unix(),
            memo: "latte",
            location_id: location.id
          },
          import.id
        )

      assert {:ok, transactions} = Importer.import(@csv, @mapping, import.id)

      assert length(transactions) == 2
      assert Enum.map(transactions, & &1.memo) == ["food", "tea"]

      all = Transactions.list_transactions_for_import(import.id)
      assert length(all) == 3
      assert Enum.map(all, & &1.memo) == ["latte", "food", "tea"]
    end
  end

  describe "parse_date/1" do
    test "parses zero-padded and non-padded dates" do
      expected = DateTime.new!(~D[2026-01-05], ~T[00:00:00]) |> DateTime.to_unix()

      assert Importer.parse_date("2026-01-05") == expected
      assert Importer.parse_date("2026-1-5") == expected
      assert Importer.parse_date("1/5/2026") == expected
      assert Importer.parse_date("01/05/2026") == expected
      assert Importer.parse_date("1/5/2026 0:00") == expected
      assert Importer.parse_date("2026-01-05 10:30:00") == expected
    end

    test "parses month-name dates like 29-NOV-2026" do
      expected = DateTime.new!(~D[2026-11-29], ~T[00:00:00]) |> DateTime.to_unix()

      assert Importer.parse_date("29-NOV-2026") == expected
      assert Importer.parse_date("29-Nov-2026") == expected

      assert Importer.parse_date("1/Jan/2026") ==
               DateTime.new!(~D[2026-01-01], ~T[00:00:00]) |> DateTime.to_unix()
    end

    test "returns 0 for unparseable dates" do
      assert Importer.parse_date("not a date") == 0
      assert Importer.parse_date("2026-13-40") == 0
    end
  end
end
