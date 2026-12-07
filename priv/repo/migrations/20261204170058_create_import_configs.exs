defmodule Budgetron.Repo.Migrations.CreateImportConfigs do
  use Ecto.Migration

  def change do
    create table(:import_configs) do
      add :name, :string, null: false
      add :column_mapping, :map, null: false

      timestamps()
    end

    create unique_index(:import_configs, [:name])
  end
end
