defmodule ArquivixNotas.Resources.IntegrationOperations do
  @moduledoc """
  Operations (sales) received by an integration connection (`/v1/integrations/operations`).

  A payment that marks an invoice as paid carries `"paymentMatch"` (`matched`,
  `already_paid`, `ambiguous`, `unmatched`, `undone`; an open string, `nil` for a
  sale that issues) and `"paidInvoiceId"`.
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc """
  Fills in the customer of an operation waiting for it. Params: `taxId`
  (required), `name` and `email`.
  """
  @spec complete_customer(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def complete_customer(client, id, params) when is_map(params) do
    Transport.request(client, :patch, path(id) <> "/customer", json: params)
  end

  @doc """
  Says which invoice an `ambiguous` or `unmatched` payment is for and marks it
  as paid. Errors 409 `ERROR_PAYMENT_NOT_PENDING`, `ERROR_PAYMENT_INVOICE_INVALID`,
  `ERROR_PAYMENT_INVOICE_ALREADY_PAID`.
  """
  @spec match_payment(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def match_payment(client, id, invoice_id),
    do: Transport.request(client, :post, path(id) <> "/match", json: %{"invoiceId" => invoice_id})

  @doc "Tries to issue the invoice of an operation again; a payment looks for its invoice again."
  @spec retry(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def retry(client, id), do: Transport.request(client, :post, path(id) <> "/retry")

  defp path(id), do: "/integrations/operations/#{Transport.segment(id)}"

  @doc "Operations waiting for an action. Options: `environment:` (`test`/`live`), `limit:`."
  @spec list_pending(Client.t(), keyword()) :: {:ok, [map()]} | {:error, Error.t()}
  def list_pending(client, opts \\ []) do
    Transport.request(client, :get, "/integrations/operations",
      query: [environment: Keyword.get(opts, :environment), limit: Keyword.get(opts, :limit)]
    )
  end

  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client, id), do: Transport.request(client, :get, path(id))

  @doc "Ignores an operation; the reason is required."
  @spec ignore(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def ignore(client, id, reason),
    do: Transport.request(client, :post, path(id) <> "/ignore", json: %{"reason" => reason})

  @doc "Resolves an operation. Params (all optional): `customer`, `sendEmail`, `service`."
  @spec resolve(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def resolve(client, id, params \\ %{}) when is_map(params),
    do: Transport.request(client, :post, path(id) <> "/resolve", json: params)
end
