defmodule ArquivixNotas.Resources.ExternalInvoices do
  @moduledoc """
  NFS-e Arquivix Notas did not issue, imported read only from the national
  portal (`/v1/external-invoices`): `"direction"` is `"issued"` (the company is
  the provider) or `"received"` (the company is the taker; `"notice"` says it
  does not count in the revenue).

  They cannot be cancelled nor replaced here: `Invoices.cancel` or
  `Invoices.substitute` with their id answers `409 ERROR_EXTERNAL_INVOICE_READ_ONLY`.

      {:ok, page} = ArquivixNotas.Resources.ExternalInvoices.list(client, direction: "issued", year: 2026)
  """

  alias ArquivixNotas.{Client, Error, Transport}
  alias ArquivixNotas.Types.Common

  @type list_option ::
          {:company_id, String.t()}
          | {:direction, String.t()}
          | {:year, pos_integer()}
          | {:limit, pos_integer()}
          | {:cursor, String.t()}

  @doc "Lists the external NFS-e, newest first (`GET /v1/external-invoices`)."
  @spec list(Client.t(), [list_option()]) :: {:ok, Common.page()} | {:error, Error.t()}
  def list(client, opts \\ []) do
    Transport.list(client, "/external-invoices", query(opts), :raw)
  end

  @doc "Lazily iterates every external NFS-e across pages."
  @spec iterate(Client.t(), [list_option()]) :: {:ok, Enumerable.t()} | {:error, Error.t()}
  def iterate(client, opts \\ []) do
    Transport.paginate(client, "/external-invoices", query(opts), :raw)
  end

  @doc """
  Reads one external NFS-e (`GET /v1/external-invoices/:id`). Keys: `"id"`,
  `"type"`, `"source"`, `"readOnly"`, `"notice"`, `"companyId"`, `"environment"`,
  `"direction"`, `"status"`, `"accessKey"`, `"nfseNumber"`, `"issuedAt"`,
  `"competenceDate"`, `"amount"`, `"providerTaxId"`, `"providerName"`,
  `"takerTaxId"`, `"takerName"`, `"serviceCode"`, `"serviceDescription"`,
  `"cancelledAt"`, `"importedAt"`.
  """
  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client, id),
    do: Transport.request(client, :get, "/external-invoices/#{Transport.segment(id)}")

  defp query(opts) do
    [
      company_id: Keyword.get(opts, :company_id),
      direction: Keyword.get(opts, :direction),
      year: Keyword.get(opts, :year),
      limit: Keyword.get(opts, :limit),
      cursor: Keyword.get(opts, :cursor)
    ]
  end
end
