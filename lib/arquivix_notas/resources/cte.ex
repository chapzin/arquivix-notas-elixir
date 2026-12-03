defmodule ArquivixNotas.Resources.Cte do
  @moduledoc """
  CT-e (road freight, model 57) at `/v1/cte`. Homologação (test) only for
  now; production is coming soon. Documents come back as plain maps.
  """

  alias ArquivixNotas.{Client, Error, Transport}
  alias ArquivixNotas.Types.Common

  @doc "Whether the carrier is credentialed at the SVRS (`GET /v1/cte/readiness`)."
  @spec readiness(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def readiness(client, company_id) do
    Transport.request(client, :get, "/cte/readiness", query: [companyId: company_id])
  end

  @doc "Issues a CT-e. Pass `idempotency_key:` to retry safely."
  @spec create(Client.t(), map(), [{:idempotency_key, String.t()}]) ::
          {:ok, map()} | {:error, Error.t()}
  def create(client, params, opts \\ []) when is_map(params) do
    Transport.request(client, :post, "/cte",
      json: params,
      idempotency_key: Keyword.get(opts, :idempotency_key)
    )
  end

  @doc "Lists CT-e. Options: `company_id:`, `status:`, `limit:`, `cursor:`."
  @spec list(Client.t(), keyword()) :: {:ok, Common.page()} | {:error, Error.t()}
  def list(client, opts \\ []), do: Transport.list(client, "/cte", list_query(opts), :raw)

  @doc "Lazily iterates every CT-e across pages (see `Invoices.iterate/2`)."
  @spec iterate(Client.t(), keyword()) :: {:ok, Enumerable.t()} | {:error, Error.t()}
  def iterate(client, opts \\ []), do: Transport.paginate(client, "/cte", list_query(opts), :raw)

  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client, id), do: Transport.request(client, :get, path(id))

  @doc "Sends a rejected CT-e again with a corrected body."
  @spec resubmit(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def resubmit(client, id, params) when is_map(params),
    do: Transport.request(client, :put, path(id), json: params)

  @spec cancel(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def cancel(client, id, justification),
    do:
      Transport.request(client, :post, path(id) <> "/cancel",
        json: %{"justification" => justification}
      )

  @doc """
  Correction letter. Each correction is a map with `"group"`, `"field"`,
  `"value"` and optional `"item"`.
  """
  @spec correct(Client.t(), String.t(), [map()]) :: {:ok, map()} | {:error, Error.t()}
  def correct(client, id, corrections) when is_list(corrections),
    do:
      Transport.request(client, :post, path(id) <> "/correction",
        json: %{"corrections" => corrections}
      )

  @spec discard(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def discard(client, id), do: Transport.request(client, :post, path(id) <> "/discard")

  @doc "Asks the SEFAZ again for a CT-e without a final answer."
  @spec sync(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def sync(client, id), do: Transport.request(client, :post, path(id) <> "/sync")

  @spec events(Client.t(), String.t()) :: {:ok, [map()]} | {:error, Error.t()}
  def events(client, id), do: Transport.request(client, :get, path(id) <> "/events")

  @spec event_xml(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def event_xml(client, id, event_id),
    do:
      Transport.request_raw(
        client,
        :get,
        path(id) <> "/events/#{Transport.segment(event_id)}/xml"
      )

  @spec pdf(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def pdf(client, id), do: Transport.request_raw(client, :get, path(id) <> "/pdf")

  @spec xml(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def xml(client, id), do: Transport.request_raw(client, :get, path(id) <> "/xml")

  defp path(id), do: "/cte/#{Transport.segment(id)}"

  defp list_query(opts) do
    [
      companyId: Keyword.get(opts, :company_id),
      status: Keyword.get(opts, :status),
      limit: Keyword.get(opts, :limit),
      cursor: Keyword.get(opts, :cursor)
    ]
  end
end
