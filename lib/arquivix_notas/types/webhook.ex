defmodule ArquivixNotas.Types.Webhook do
  @moduledoc """
  Wire shapes of webhook configs, deliveries and delivery stats, plus the
  canonical list of webhook events.
  """

  @events [
    "nfse.invoice.authorized",
    "nfse.invoice.rejected",
    "nfse.invoice.failed",
    "nfse.invoice.reconciliation_required",
    "nfse.invoice.manual_review",
    "nfse.invoice.documents_ready",
    "nfse.invoice.email_sent",
    "nfse.invoice.email_failed",
    "nfse.invoice.fiscal_discrepancy",
    "nfse.invoice.cancelled",
    "nfse.invoice.cancellation_rejected",
    "nfse.invoice.taker_rejected",
    "nfe.document.authorized",
    "nfe.document.rejected",
    "nfe.document.denied",
    "nfe.document.failed",
    "nfe.document.reconciliation_required",
    "nfe.document.manual_review",
    "nfe.document.documents_ready",
    "nfe.document.email_sent",
    "nfe.document.email_failed",
    "nfe.document.cancelled",
    "nfe.document.cancellation_rejected",
    "nfe.document.corrected",
    "nfe.inutilization.completed",
    "nfe.inutilization.rejected",
    "nfce.document.authorized",
    "nfce.document.rejected",
    "nfce.document.denied",
    "nfce.document.failed",
    "nfce.document.reconciliation_required",
    "nfce.document.manual_review",
    "nfce.document.documents_ready",
    "nfce.document.email_sent",
    "nfce.document.email_failed",
    "nfce.document.cancelled",
    "nfce.document.cancellation_rejected",
    "nfce.inutilization.completed",
    "nfce.inutilization.rejected",
    "nfce.contingency.deadline_near",
    "nfe.contingency.entered",
    "nfe.contingency.exited",
    "cte.document.authorized",
    "cte.document.rejected",
    "cte.document.denied",
    "cte.document.reconciliation_required",
    "cte.document.manual_review",
    "cte.document.cancelled",
    "cte.document.cancellation_rejected",
    "cte.document.corrected",
    "nfse.invoice.viewed"
  ]

  @typedoc """
  Webhook event wire value - one of the canonical 50 events from `events/0`
  (`nfse.invoice.*`, `nfe.document.*`, `nfe.inutilization.*`, `nfce.*` and
  `cte.document.*`). The
  `webhook.test` event is only sent by `Webhooks.test/2` and cannot be
  subscribed.
  """
  @type event :: String.t()

  @typedoc """
  Environment wire value: "test" | "live". A webhook created with an API key
  is tied to that key's environment and only receives its events: a
  `arquivix_test_` key cannot reach live webhooks. Destinations that resolve to
  private, loopback, link-local, CGNAT or other non-public addresses are
  refused when registered and when delivered.
  """
  @type environment :: String.t()

  @doc "The canonical 12 webhook events."
  @spec events() :: [String.t()]
  def events, do: @events

  defstruct [:id, :url, :events, :active, :createdAt, :updatedAt]

  @type t :: %__MODULE__{
          id: String.t(),
          url: String.t(),
          events: [String.t()],
          active: boolean(),
          createdAt: String.t(),
          updatedAt: String.t()
        }

  @typedoc """
  A webhook config including its signing secret - returned only by
  `ArquivixNotas.Resources.Webhooks.create/2`.
  """
  @type with_secret :: map()

  @typedoc "Params for `ArquivixNotas.Resources.Webhooks.create/2`: `%{url:, events:}`."
  @type create_params :: map()

  @typedoc """
  Stats returned by `Deliveries.stats/2`: a plain JSON string-keyed map of
  integers under the keys `total`, `sent`, `failed`, `pending`, `delayed`.
  """
  @type delivery_stats :: %{optional(String.t()) => term()}

  defmodule Delivery do
    @moduledoc "Wire shape of a webhook delivery attempt."

    defstruct [
      :id,
      :tenantId,
      :webhookConfigId,
      :eventType,
      :environment,
      :url,
      :payload,
      :statusCode,
      :responseBody,
      :errorMessage,
      :status,
      :durationMs,
      :retryCount,
      :nextRetryAt,
      :lastError,
      :createdAt
    ]

    @type t :: %__MODULE__{
            id: String.t(),
            tenantId: String.t(),
            webhookConfigId: String.t(),
            eventType: String.t(),
            environment: ArquivixNotas.Types.Webhook.environment(),
            url: String.t(),
            payload: map(),
            statusCode: integer() | nil,
            responseBody: term(),
            errorMessage: String.t() | nil,
            status: String.t(),
            durationMs: integer() | nil,
            retryCount: integer(),
            nextRetryAt: String.t() | nil,
            lastError: String.t() | nil,
            createdAt: String.t()
          }
  end

  @type delivery :: Delivery.t()
end
