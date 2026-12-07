defmodule Budgetron.Transactions.Transaction do
  use TypedEctoSchema
  import Ecto.Changeset

  typed_schema "transactions" do
    field :amount, :decimal
    # Unix timestamp
    field :date, :integer
    field :memo, :string
    belongs_to :location, Budgetron.Locations.Location
    belongs_to :category, Budgetron.Categories.Category
    belongs_to :import, Budgetron.Imports.Import

    timestamps()
  end

  @doc false
  def changeset(transaction, attrs) do
    transaction
    |> cast(attrs, [:amount, :date, :memo, :location_id, :category_id])
    |> validate_required([:amount, :date, :location_id])
    |> validate_number(:amount, greater_than: 0)
  end
end
