defmodule ArquivixNotas.Resources.IntegrationPayments do
  @moduledoc """
  Payments from connected platforms that marked no invoice as paid
  (`/v1/integrations/payments`).
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc """
  Payments whose `"paymentMatch"` is `ambiguous` (see `"candidates"`: `invoiceId`,
  `nfseNumber`, `amountCents`, `issuedAt`, `paidAt`) or `unmatched`, newest first.
  Options: `environment:` (`test`/`live`), `limit:` (1 to 100).
  """
  @spec list_unmatched(Client.t(), keyword()) :: {:ok, [map()]} | {:error, Error.t()}
  def list_unmatched(client, opts \\ []) do
    Transport.request(client, :get, "/integrations/payments/unmatched",
      query: [environment: Keyword.get(opts, :environment), limit: Keyword.get(opts, :limit)]
    )
  end
end
