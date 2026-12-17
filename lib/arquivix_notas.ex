defmodule ArquivixNotas do
  @moduledoc """
  Official Elixir SDK for the Arquivix NFS-e API.

  All 150 operations of the public API contract 0.8.0 (`spec/openapi.json`),
  cursor pagination, envelope unwrapping and result-style errors.

  ## Quickstart

      client = ArquivixNotas.new(api_key: "arquivix_test_...")

      {:ok, page} = ArquivixNotas.Resources.Companies.list(client, limit: 10)
      page.data          #=> [%{"id" => "comp_...", "legalName" => "..."}, ...]
      page.pagination    #=> %{"limit" => 10, "hasMore" => true, "nextCursor" => "..."}

      {:ok, invoice} =
        ArquivixNotas.Resources.Invoices.create(client, %{
          "customer" => %{"name" => "Ada Lovelace", "taxId" => "12345678900"},
          "service" => %{"code" => "0101", "municipalityCode" => "3550308"},
          "amount" => 10.5,
          "competenceDate" => "2026-10-01"
        })

  ## Results, never exceptions

  Every API, network or timeout failure is returned - never raised:

      case ArquivixNotas.Resources.Companies.get(client, "comp_missing") do
        {:ok, company} -> company
        {:error, %ArquivixNotas.Error{status: 404, code: code, request_id: rid}} -> {code, rid}
      end

  Construction problems (missing API key, invalid base URL) raise
  `ArgumentError`. The one documented raising site is a page failure *after*
  the first page of an `iterate` stream.

  ## Configuration

  See `ArquivixNotas.Client` for all options; `ARQUIVIX_API_KEY`, `ARQUIVIX_BASE_URL`
  and `ARQUIVIX_API_PREFIX` are picked up from the environment.

  ## Modules

    * `ArquivixNotas.Client` - connection/config struct.
    * `ArquivixNotas.Error` - the single error type.
    * `ArquivixNotas.Webhooks` - `verify_signature_v1/5` (HMAC-SHA256 with timestamp; `verify_signature/3` is deprecated).
    * `ArquivixNotas.Resources.*` - `Companies`, `Certificates`, `Invoices`,
      `InvoicePackage`, `Customers`, `Cnpj`, `ServiceFavorites`,
      `AccountantPackage`, `Schedules`, `Imports`, `FiscalProfiles`,
      `ServiceTaxProfiles`, `DpsSequence`, `FiscalPortal`, `Integrations`,
      `IntegrationConnections`, `IntegrationOperations`, `IntegrationPayments`, `Webhooks`
      (+ `Webhooks.Deliveries`), `Credits`, `Billing`, `Health`.
    * `ArquivixNotas.Types.*` - wire types mirroring the Node SDK.
  """

  @version Mix.Project.config()[:version]

  @doc "Builds a `ArquivixNotas.Client` from options/environment (raises `ArgumentError` when misconfigured)."
  @spec new([ArquivixNotas.Client.option()]) :: ArquivixNotas.Client.t()
  def new(opts \\ []), do: ArquivixNotas.Client.new(opts)

  @doc "The SDK version."
  @spec version() :: String.t()
  def version, do: @version
end
