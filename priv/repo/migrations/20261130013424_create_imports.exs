defmodule Budgetron.Repo.Migrations.CreateImports do
  use Ecto.Migration

  def change do
    create table(:imports) do
      add :filename, :string, null: false
      add :filesize, :integer, null: false
      add :csv_content, :text, null: false
      add :column_mapping, :map
      add :status, :string, null: false, default: "pending"
      add :error, :string
      timestamps()
    end

    alter table(:transactions) do
      add :import_id, references(:imports, on_delete: :nilify_all)
    end

    create index(:transactions, [:import_id])
  end
end
