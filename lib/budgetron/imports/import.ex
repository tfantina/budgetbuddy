defmodule Budgetron.Imports.Import do
  use Ecto.Schema
  import Ecto.Changeset

  schema "imports" do
    field :filename, :string
    field :filesize, :integer
    field :csv_content, :string
    field :column_mapping, :map
    field :status, :string, default: "pending"
    field :error, :string

    timestamps()
  end

  @doc false
  def changeset(import, attrs) do
    import
    |> cast(attrs, [:filename, :filesize, :csv_content, :column_mapping, :status, :error])
    |> validate_required([:filename, :csv_content, :filesize])
    |> validate_inclusion(:status, ~w(pending processing completed failed))
  end
end
