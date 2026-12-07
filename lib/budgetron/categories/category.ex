defmodule Budgetron.Categories.Category do
  use TypedEctoSchema
  import Ecto.Changeset

  typed_schema "categories" do
    field :name, :string
    has_many :transactions, Budgetron.Transactions.Transaction
    has_many :location_categories, Budgetron.LocationCategories.LocationCategory

    timestamps()
  end

  @doc false
  def changeset(category, attrs) do
    category
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> unique_constraint(:name)
  end
end
