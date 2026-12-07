defmodule BudgetronWeb.TransactionHTML do
  @moduledoc """
  This module contains pages rendered by TransactionController.

  See the `transaction_html` directory for all templates available.
  """
  use BudgetronWeb, :html

  import BudgetronWeb.Helpers.DateHelpers

  embed_templates "transaction_html/*"

  def format_amount(amount), do: "$" <> (amount |> Decimal.round(2) |> Decimal.to_string())
end
