defmodule BudgetronWeb.ImportHTML do
  @moduledoc """
  This module contains pages rendered by ImportController.

  See the `import_html` directory for all templates available.
  """
  use BudgetronWeb, :html

  embed_templates "import_html/*"
end
