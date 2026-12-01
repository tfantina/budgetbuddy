defmodule Budgetron.Imports.Importer do
  @moduledoc """
  Main module for importing transactions from CSV files.
  """

  alias Budgetron.Transactions
  alias Budgetron.Imports.CSVParser
  alias Budgetron.Imports.LocationMatcher
  alias Budgetron.Imports.Categorizer

  @doc """
  Imports transactions from a CSV file with the given column mapping.

  Returns a list of created transactions.
  """
  def import(csv_content, column_mapping, import_id) do
    # Parse CSV
    {_headers, rows} = CSVParser.parse_with_headers(csv_content)

    # Map rows to transaction data
    mapped_rows = map_rows(rows, column_mapping)

    # Resume from the last created transaction to avoid duplicates on re-run
    mapped_rows = drop_already_imported(mapped_rows, import_id)

    # Process each row: find/create location, create transaction
    transactions =
      Enum.map(mapped_rows, fn row_data ->
        # Find or create location
        {:ok, location} = LocationMatcher.find_or_create_location(row_data.location)

        # Parse date to Unix timestamp
        timestamp = parse_date(row_data.date)

        # Parse amount
        amount = parse_amount(row_data.amount)

        # Create transaction
        Transactions.create_transaction(
          %{
            amount: amount,
            date: timestamp,
            memo: row_data.memo,
            location_id: location.id
          },
          import_id
        )
      end)
      |> Enum.filter(&match?({:ok, _}, &1))
      |> Enum.map(fn {:ok, t} -> t end)

    # Auto-categorize transactions
    categorized_transactions = Categorizer.categorize_all(transactions)

    # Update transactions with categories
    Enum.map(categorized_transactions, fn transaction ->
      if transaction.category_id do
        Transactions.update_transaction(transaction, %{category_id: transaction.category_id})
      else
        transaction
      end
    end)

    {:ok, categorized_transactions}
  end

  defp map_rows(rows, column_mapping) do
    Enum.map(rows, fn row ->
      %{
        amount: row[column_mapping["amount"]],
        date: row[column_mapping["date"]],
        location: row[column_mapping["location"]],
        memo: row[column_mapping["memo"]]
      }
    end)
  end

  defp drop_already_imported(mapped_rows, import_id) do
    case Transactions.last_transaction_for_import(import_id) do
      nil ->
        mapped_rows

      last_transaction ->
        case find_row_index(mapped_rows, last_transaction) do
          nil -> mapped_rows
          index -> Enum.drop(mapped_rows, index + 1)
        end
    end
  end

  defp find_row_index(mapped_rows, transaction) do
    Enum.find_index(mapped_rows, fn row -> row_matches_transaction?(row, transaction) end)
  end

  defp row_matches_transaction?(row, transaction) do
    row_date = parse_date(row.date)
    row_amount = parse_amount(row.amount)

    row_date == transaction.date and
      row_amount != nil and
      Decimal.compare(row_amount, transaction.amount) == :eq and
      LocationMatcher.normalize(row.location || "") ==
        LocationMatcher.normalize(transaction.location.name)
  end

  @doc """
  Parses a date string to Unix timestamp.

  Supports various date formats:
  - YYYY-MM-DD
  - MM/DD/YYYY
  - DD-MM-YYYY
  - And others via DateTime parsing
  """
  def parse_date(date_string) when is_binary(date_string) do
    date_string
    |> String.trim()
    |> parse_date_string()
  end

  defp parse_date_string(date_string) do
    # Try parsing as Date
    case Date.from_iso8601(date_string) do
      {:ok, date} ->
        # Convert Date to DateTime at start of day
        DateTime.new!(date, ~T[00:00:00])
        |> DateTime.to_unix()

      _ ->
        # Try other formats
        try do
          # Try MM/DD/YYYY or DD-MM-YYYY
          parts = String.split(date_string, ["/", "-"])

          case parts do
            [year, month, day] when byte_size(year) == 4 ->
              Date.from_iso8601("#{year}-#{month}-#{day}")

            [month, day, year] when byte_size(year) == 4 ->
              Date.from_iso8601("#{year}-#{month}-#{day}")

            [day, month, year] when byte_size(year) == 4 ->
              Date.from_iso8601("#{year}-#{month}-#{day}")

            _ ->
              # Try DateTime parsing
              DateTime.from_iso8601(date_string)
          end
          |> case do
            {:ok, %DateTime{} = dt} -> DateTime.to_unix(dt)
            {:ok, %Date{} = d} -> DateTime.new!(d, ~T[00:00:00]) |> DateTime.to_unix()
            # Default to epoch if parsing fails
            _ -> 0
          end
        rescue
          _ -> 0
        end
    end
  end

  @doc """
  Parses an amount string to Decimal.

  Handles currency symbols and commas.
  """
  def parse_amount(amount_string) when is_binary(amount_string) do
    amount_string
    |> String.trim()
    |> String.replace(~r/[^\d.,-]/, "")
    |> String.replace(",", "")
    |> case do
      "" -> nil
      val -> val |> String.to_float() |> Decimal.from_float()
    end
  end
end
