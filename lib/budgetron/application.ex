defmodule Budgetron.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      BudgetronWeb.Telemetry,
      Budgetron.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:budgetron, :ecto_repos), skip: skip_migrations?()},
      {DNSCluster, query: Application.get_env(:budgetron, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Budgetron.PubSub},
      # Start a worker by calling: Budgetron.Worker.start_link(arg)
      # {Budgetron.Worker, arg},
      # Start to serve requests, typically the last entry
      BudgetronWeb.Endpoint
    ]

    children = children ++ maybe_import_processor()

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Budgetron.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    BudgetronWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp maybe_import_processor do
    if Application.get_env(:budgetron, :start_import_processor, true) do
      [Budgetron.Imports.ImportProcessor]
    else
      []
    end
  end

  defp skip_migrations?() do
    # By default, sqlite migrations are run when using a release
    System.get_env("RELEASE_NAME") == nil
  end
end
