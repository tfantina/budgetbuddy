defmodule Budgetron.ImportsTest do
  use Budgetron.DataCase, async: true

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
      {:ok, import} = Imports.create_import(%{filename: "a.csv", csv_content: "x"})
      assert import.status == "pending"
    end
  end
end
