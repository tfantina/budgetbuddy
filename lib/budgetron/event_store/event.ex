defmodule Budgetron.EventStore.Event do
  use TypedEctoSchema
  import Ecto.Changeset

  typed_schema "events" do
    field :event_type, :string
    field :aggregate_type, :string
    field :aggregate_id, Ecto.UUID
    field :data, :map
    field :timestamp, :integer
    field :version, :integer

    timestamps()
  end

  @doc false
  def changeset(event, attrs) do
    event
    |> cast(attrs, [:event_type, :aggregate_type, :aggregate_id, :data, :timestamp, :version])
    |> validate_required([
      :event_type,
      :aggregate_type,
      :aggregate_id,
      :data,
      :timestamp,
      :version
    ])
    |> unique_constraint(:aggregate_id,
      name: :events_aggregate_id_version_unique,
      message: "version already exists"
    )
  end
end
