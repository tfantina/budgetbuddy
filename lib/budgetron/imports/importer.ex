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
    # Drop any time portion ("2026-01-05 10:30:00" -> "2026-01-05")
    date_part = date_string |> String.split(" ") |> hd()

    case Date.from_iso8601(date_part) do
      {:ok, date} ->
        DateTime.new!(date, ~T[00:00:00])
        |> DateTime.to_unix()

      _ ->
        parse_split_date(date_part)
    end
  end

  @month_names %{
    "jan" => 1,
    "feb" => 2,
    "mar" => 3,
    "apr" => 4,
    "may" => 5,
    "jun" => 6,
    "jul" => 7,
    "aug" => 8,
    "sep" => 9,
    "oct" => 10,
    "nov" => 11,
    "dec" => 12
  }

  defp parse_split_date(date_string) do
    # Handles YYYY-M-D, M/D/YYYY, D-M-YYYY, D-MON-YYYY (year identified by 4 digits)
    case String.split(date_string, ["/", "-"]) do
      [a, b, c] ->
        {year, month, day} = order_parts(a, b, c)

        with {y, ""} <- Integer.parse(year),
             m when is_integer(m) <- parse_month(month),
             {d, ""} <- Integer.parse(day),
             {:ok, date} <- Date.new(y, m, d) do
          DateTime.new!(date, ~T[00:00:00]) |> DateTime.to_unix()
        else
          _ -> parse_datetime(date_string)
        end

      _ ->
        parse_datetime(date_string)
    end
  end

  defp parse_month(part) do
    case Integer.parse(part) do
      {m, ""} -> m
      _ -> Map.get(@month_names, String.downcase(part))
    end
  end

  defp order_parts(a, b, c) do
    cond do
      byte_size(a) == 4 -> {a, b, c}
      byte_size(c) == 4 and month_name?(b) -> {c, b, a}
      byte_size(c) == 4 -> {c, a, b}
      true -> {a, b, c}
    end
  end

  defp month_name?(part) do
    case Integer.parse(part) do
      {_, ""} -> false
      _ -> Map.has_key?(@month_names, String.downcase(part))
    end
  end

  defp parse_datetime(date_string) do
    date_string
    |> String.replace(" ", "T", global: false)
    |> DateTime.from_iso8601()
    |> case do
      {:ok, dt, _offset} -> DateTime.to_unix(dt)
      _ -> 0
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
