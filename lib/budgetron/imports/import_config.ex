defmodule Budgetron.Imports.ImportConfig do
  use TypedEctoSchema
  import Ecto.Changeset

  typed_schema "import_configs" do
    field :name, :string
    field :column_mapping, :map

    timestamps()
  end

  @doc false
  def changeset(import_config, attrs) do
    import_config
    |> cast(attrs, [:name, :column_mapping])
    |> validate_required([:name, :column_mapping])
    |> unique_constraint(:name)
  end
end
