defmodule Budgetron.ImportsTest do
  use Budgetron.DataCase, async: false

  alias Budgetron.Imports

  describe "create_import/1" do
    test "stores filename and filesize in bytes" do
      csv = "Date,Amount\n2026-01-01,10.00\n"

      assert {:ok, import} =
               Imports.create_import(%{
                 filename: "transactions.csv",
                 filesize: byte_size(csv),
                 csv_content: csv
               })

      assert import.filename == "transactions.csv"
      assert import.filesize == byte_size(csv)
    end

    test "defaults status to pending" do
      {:ok, import} = Imports.create_import(%{filename: "a.csv", filesize: 1, csv_content: "x"})
      assert import.status == "pending"
    end
  end

  describe "import configs" do
    test "create_import_config/1 saves a named mapping and list_import_configs/0 returns it" do
      mapping = %{"amount" => "Amount", "date" => "Date"}

      assert {:ok, config} =
               Imports.create_import_config(%{name: "savings", column_mapping: mapping})

      assert config.name == "savings"
      assert config.column_mapping == mapping

      assert [%{name: "savings"}] = Imports.list_import_configs()
    end

    test "config names must be unique" do
      Imports.create_import_config(%{name: "savings", column_mapping: %{}})

      assert {:error, changeset} =
               Imports.create_import_config(%{name: "savings", column_mapping: %{}})

      assert errors_on(changeset).name == ["has already been taken"]
    end
  end
end
