defmodule ArquivixNotas.Resources.Invoices do
  @moduledoc """
  NFS-e invoice lifecycle: create, create in batch, read, list, iterate, events,
  downloads, email, cancellation, substitution, overview and manual review.

  Resources come straight in the response `data`, so `{:ok, invoice}` is the
  invoice map itself (camelCase wire keys, unchanged).
  """

  alias ArquivixNotas.{Client, Error, Transport}
  alias ArquivixNotas.Types.{Common, Invoice}

  @type list_option ::
          {:company_id, String.t()}
          | {:status, Invoice.status()}
          | {:from, String.t()}
          | {:to, String.t()}
          | {:external_id, String.t()}
          | {:customer_tax_id, String.t()}
          | {:type, String.t()}
          | {:origin, String.t()}
          | {:payment, String.t()}
          | {:limit, pos_integer()}
          | {:cursor, String.t()}

  @type option ::
          {:idempotency_key, String.t()}
          | {:limit, pos_integer()}
          | {:cursor, String.t()}

  @doc """
  Creates an invoice (`POST /v1/invoices`).

  Pass `idempotency_key:` to send the `Idempotency-Key` header. The response
  is `202 Accepted`.

  `{:ok, data}` is an invoice (`"status" => "queued"`) for
  `"options" => %{"type" => "IMMEDIATE"}` (the default). With `"SCHEDULE"` or
  `"RECURRING"` (the latter also takes `"options" => %{"recurrence" =>
  %{"frequency" => "WEEKLY" | "BIWEEKLY" | "MONTHLY", "endsOn" => ...}}`) it is
  a **schedule** instead (snake_case fields: `"kind"`, `"next_run_on"`, ...);
  the note only exists when the schedule runs. Follow it with
  `ArquivixNotas.Resources.Schedules`.
  """
  @spec create(Client.t(), Invoice.create_params(), [{:idempotency_key, String.t()}]) ::
          {:ok, Invoice.created()} | {:error, Error.t()}
  def create(client, params, opts \\ []) when is_map(params) do
    Transport.request(client, :post, "/invoices",
      json: params,
      idempotency_key: Keyword.get(opts, :idempotency_key)
    )
  end

  @doc """
  Creates 1 to 50 invoices in one call (`POST /v1/invoices/batches`), for one
  company or several.

  Each item takes the keys of `create/3` plus an optional `"idempotencyKey"`
  (up to 255 characters); the `Idempotency-Key` header is not used by this
  route. Items are checked one by one: valid ones are saved together, invalid
  ones come back `"rejected"` and are not saved. Match each result's `"index"`
  to the item you sent, fix only the rejected ones and send them again.
  """
  @spec create_batch(Client.t(), [Invoice.batch_item()]) ::
          {:ok, Invoice.batch_summary()} | {:error, Error.t()}
  def create_batch(client, invoices) when is_list(invoices) do
    Transport.request(client, :post, "/invoices/batches", json: %{"invoices" => invoices})
  end

  @doc """
  Estimates the taxes of an invoice without issuing, storing or charging
  anything (`POST /v1/invoices/calculate`).

  Takes the same params as `create/3`. A fiscal gap is not an error: the
  result has `"status" => "blocked"` with `"blocking"` and `"pendingFields"`.
  Money values are decimal strings.
  """
  @spec calculate(Client.t(), Invoice.create_params()) :: {:ok, map()} | {:error, Error.t()}
  def calculate(client, params) when is_map(params) do
    Transport.request(client, :post, "/invoices/calculate", json: params)
  end

  @doc """
  Reads an invoice (`GET /v1/invoices/:id`).

  For an NFS-e with an error, `"explainedError"` explains it in plain
  Portuguese: `"codigo"`, `"mensagem_leiga"`, `"campo"`, `"tela"` (the panel
  screen where it is fixed: `"nota.cliente"`, `"nota.servico"`, `"nota.data"`,
  `"empresa"`, `"empresa.numeracao"`, `"empresa.certificado"` or `nil`),
  `"onde_corrigir"` (plain text or `nil`), `"acao"` (`"corrigir_campo"`,
  `"tentar_depois"`, `"falar_com_contador"`, `"cadastrar_na_prefeitura"` or
  `"falar_com_suporte"`), `"reconhecido"` and `"mensagem_original"`.
  """
  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client, id) do
    Transport.request(client, :get, "/invoices/#{Transport.segment(id)}")
  end

  @doc """
  Lists invoices (`GET /v1/invoices`) with cursor pagination.

  Filters use snake_case options (`company_id:`, `external_id:`) and are sent
  on the wire as `companyId`, `externalId`, etc. `payment:` is `"receivable"`
  (authorized and not paid), `"viewed"` (not paid, the customer opened the
  link) or `"paid"`; NFS-e only.
  """
  @spec list(Client.t(), [list_option()]) :: {:ok, Common.page()} | {:error, Error.t()}
  def list(client, opts \\ []) do
    Transport.list(client, "/invoices", list_query(opts), :raw)
  end

  @doc """
  Lazily iterates every invoice across pages.

  The first page is fetched eagerly: `{:error, error}` means it failed and
  nothing was produced; `{:ok, stream}` yields invoices one by one. A failure
  in a later page raises the `%ArquivixNotas.Error{}` while consuming the stream.
  """
  @spec iterate(Client.t(), [list_option()]) :: {:ok, Enumerable.t()} | {:error, Error.t()}
  def iterate(client, opts \\ []) do
    Transport.paginate(client, "/invoices", list_query(opts), :raw)
  end

  @doc "Lists an invoice's events (`GET /v1/invoices/:id/events`)."
  @spec events(Client.t(), String.t(), [option()]) :: {:ok, Common.page()} | {:error, Error.t()}
  def events(client, id, opts \\ []) do
    query = [limit: Keyword.get(opts, :limit), cursor: Keyword.get(opts, :cursor)]

    Transport.list(client, "/invoices/#{Transport.segment(id)}/events", query, :raw)
  end

  @doc "Downloads the invoice PDF (`GET /v1/invoices/:id/pdf`) as raw bytes."
  @spec pdf(Client.t(), String.t()) :: {:ok, Invoice.download()} | {:error, Error.t()}
  def pdf(client, id, opts \\ []) do
    Transport.request_raw(client, :get, "/invoices/#{Transport.segment(id)}/pdf",
      query: [layout: Keyword.get(opts, :layout)]
    )
  end

  @doc "Downloads the invoice XML (`GET /v1/invoices/:id/xml`) as raw bytes."
  @spec xml(Client.t(), String.t()) :: {:ok, Invoice.download()} | {:error, Error.t()}
  def xml(client, id) do
    Transport.request_raw(client, :get, "/invoices/#{Transport.segment(id)}/xml")
  end

  @doc """
  Creates a short-lived signed download URL
  (`POST /v1/invoices/:id/download-url`).

  `format` is `:pdf` or `:xml` (sent as `"pdf"`/`"xml"`).
  """
  @spec download_url(Client.t(), String.t(), Invoice.download_format()) ::
          {:ok, map()} | {:error, Error.t()}
  def download_url(client, id, format) do
    Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/download-url",
      json: %{format: format}
    )
  end

  @doc """
  Cancels an invoice (`POST /v1/invoices/:id/cancel`).

  `reason` is `"issue_error"`, `"service_not_provided"` or `"other"`. The
  `description:` option (15 to 255 characters) is required to cancel an
  authorized or processing invoice and optional for a queued one.

  A queued invoice is cancelled at once (`"status" => "cancelled"`); an
  authorized one moves to `"cancelling"` while the cancellation is processed,
  and a processing one stays `"processing"` with `"cancellationRequestedAt"`
  set. Call `get/2` later: `"cancelled"` when done, or back to `"authorized"`
  with `"lastErrorCode"` when the cancellation was rejected.
  """
  @spec cancel(Client.t(), String.t(), Invoice.cancellation_reason(), [{:description, String.t()}]) ::
          {:ok, map()} | {:error, Error.t()}
  def cancel(client, id, reason, opts \\ []) do
    body =
      case Keyword.get(opts, :description) do
        nil -> %{"reason" => reason}
        description -> %{"reason" => reason, "description" => description}
      end

    Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/cancel", json: body)
  end

  @doc """
  Triggers the fiscal document email (`POST /v1/invoices/:id/email`).

  Pass `idempotency_key:` to send the `Idempotency-Key` header, and `email:`
  to send to another address than the customer's. The response is
  `202 Accepted`.
  """
  @spec send_email(Client.t(), String.t(), [{:idempotency_key, String.t()} | {:email, String.t()}]) ::
          {:ok, map()} | {:error, Error.t()}
  def send_email(client, id, opts \\ []) do
    json =
      case Keyword.get(opts, :email) do
        nil -> []
        email -> [json: %{"email" => email}]
      end

    Transport.request(
      client,
      :post,
      "/invoices/#{Transport.segment(id)}/email",
      [idempotency_key: Keyword.get(opts, :idempotency_key)] ++ json
    )
  end

  @doc """
  Substitutes an authorized invoice with a corrected one
  (`POST /v1/invoices/:id/substitute`, answers `202` with the new invoice).

  `params` takes `"description"` (why, required) and, to change them,
  `"service" => %{"description" => ...}`, `"purchaseOrder"` and `"notes"`.
  Pass `idempotency_key:` to send the `Idempotency-Key` header. A non-substitutable
  invoice fails with `ERROR_INVOICE_NOT_SUBSTITUTABLE`.
  """
  @spec substitute(Client.t(), String.t(), map(), [{:idempotency_key, String.t()}]) ::
          {:ok, map()} | {:error, Error.t()}
  def substitute(client, id, params, opts \\ []) when is_map(params) do
    Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/substitute",
      json: params,
      idempotency_key: Keyword.get(opts, :idempotency_key)
    )
  end

  @doc """
  Counts and totals of the tenant's invoices (`GET /v1/invoices/overview`).

  `period:` is `"7d"` (default) or `"30d"`. `source:` is `"arquivix"`
  (default, only the notes issued here), `"all"` (also the NFS-e the company
  issued elsewhere, imported from the national portal) or `"external"`. An
  external note comes in `"recentInvoices"` as a read only short line with
  `"source" => "external"`.
  """
  @spec overview(Client.t(), [{:period, String.t()} | {:source, String.t()}]) ::
          {:ok, map()} | {:error, Error.t()}
  def overview(client, opts \\ []) do
    Transport.request(client, :get, "/invoices/overview",
      query: [period: Keyword.get(opts, :period), source: Keyword.get(opts, :source)]
    )
  end

  @doc """
  Resolves invoices stuck in `manual_review` (`POST /v1/invoices/review`,
  up to 100, answers `202`).

  `action` is `"retry"` or `"discard"`.
  """
  @spec review(Client.t(), String.t(), [String.t()]) :: {:ok, map()} | {:error, Error.t()}
  def review(client, action, invoice_ids) when is_list(invoice_ids) do
    Transport.request(client, :post, "/invoices/review",
      json: %{"action" => action, "invoiceIds" => invoice_ids}
    )
  end

  defp list_query(opts) do
    [
      companyId: Keyword.get(opts, :company_id),
      status: Keyword.get(opts, :status),
      from: Keyword.get(opts, :from),
      to: Keyword.get(opts, :to),
      externalId: Keyword.get(opts, :external_id),
      customerTaxId: Keyword.get(opts, :customer_tax_id),
      type: Keyword.get(opts, :type),
      origin: Keyword.get(opts, :origin),
      payment: Keyword.get(opts, :payment),
      limit: Keyword.get(opts, :limit),
      cursor: Keyword.get(opts, :cursor)
    ]
  end

  @doc "Validates an NF-e or NFC-e without issuing it. Option: `include_xml: true`."
  @spec validate(Client.t(), map(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def validate(client, params, opts \\ []) when is_map(params) do
    Transport.request(client, :post, "/invoices/validate",
      json: params,
      query: [includeXml: Keyword.get(opts, :include_xml)]
    )
  end

  @spec get_by_external_id(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get_by_external_id(client, external_id),
    do: Transport.request(client, :get, "/invoices/external/#{Transport.segment(external_id)}")

  @doc "Sends a rejected NF-e or NFC-e again with a corrected body."
  @spec resubmit(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def resubmit(client, id, params) when is_map(params),
    do: Transport.request(client, :put, "/invoices/#{Transport.segment(id)}", json: params)

  @doc "Correction letter of an authorized NF-e."
  @spec correct(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def correct(client, id, correction) do
    Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/corrections",
      json: %{"correction" => correction}
    )
  end

  @doc """
  Static Pix (`copiaECola`, `amount`) of an authorized note. When the amount
  the customer pays is in doubt both are `nil` and `"unavailable"` says why
  (`"code"`, `"message"`); otherwise `"unavailable"` is `nil`.
  """
  @spec pix(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def pix(client, id),
    do: Transport.request(client, :get, "/invoices/#{Transport.segment(id)}/pix")

  @doc "Marks the note paid by hand (`paidAt`); nothing is reconciled automatically."
  @spec mark_paid(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def mark_paid(client, id),
    do: Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/paid")

  @doc """
  Sets the due date and the payment reminder of one NFS-e
  (`PUT /v1/invoices/:id/payment-terms`).

  `due_date` is `"YYYY-MM-DD"` or `nil` (removes it); `reminder` is `true`,
  `false` or `nil` (follows the company setting). Both keys are always sent.
  Errors: `409 ERROR_INVOICE_NOT_PAYABLE`, `422 ERROR_PAYMENT_DUE_DATE_INVALID`.
  """
  @spec set_payment_terms(Client.t(), String.t(), String.t() | nil, boolean() | nil) ::
          {:ok, map()} | {:error, Error.t()}
  def set_payment_terms(client, id, due_date, reminder) do
    Transport.request(client, :put, "/invoices/#{Transport.segment(id)}/payment-terms",
      json: %{"dueDate" => due_date, "reminder" => reminder}
    )
  end

  @doc "Undoes `mark_paid/2`."
  @spec unmark_paid(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def unmark_paid(client, id),
    do: Transport.request(client, :delete, "/invoices/#{Transport.segment(id)}/paid")

  @spec discard(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def discard(client, id),
    do: Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/discard")

  @doc "Asks the SEFAZ again for a document without a final answer."
  @spec sync(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def sync(client, id),
    do: Transport.request(client, :post, "/invoices/#{Transport.segment(id)}/sync")

  @spec event_xml(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def event_xml(client, id, event_id) do
    Transport.request_raw(
      client,
      :get,
      "/invoices/#{Transport.segment(id)}/events/#{Transport.segment(event_id)}/xml"
    )
  end

  @doc "Last number used in each series. `type` is `nfe` or `nfce`; option `company_id:`."
  @spec numbering(Client.t(), String.t(), keyword()) :: {:ok, [map()]} | {:error, Error.t()}
  def numbering(client, type, opts \\ []) do
    Transport.request(client, :get, "/invoices/numbering",
      query: [type: type, companyId: Keyword.get(opts, :company_id)]
    )
  end

  @doc "Ranges of skipped numbers. `type` is `nfe` or `nfce`; option `company_id:`."
  @spec number_gaps(Client.t(), String.t(), keyword()) :: {:ok, [map()]} | {:error, Error.t()}
  def number_gaps(client, type, opts \\ []) do
    Transport.request(client, :get, "/invoices/number-gaps",
      query: [type: type, companyId: Keyword.get(opts, :company_id)]
    )
  end

  @doc """
  Inutilizes a range of numbers. Params: `"type"`, `"companyId"`, `"series"`,
  `"start"`, `"end"`, `"justification"`. Pass `idempotency_key:` to retry safely.
  """
  @spec create_inutilization(Client.t(), map(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def create_inutilization(client, params, opts \\ []) when is_map(params) do
    Transport.request(client, :post, "/invoices/inutilizations",
      json: params,
      idempotency_key: Keyword.get(opts, :idempotency_key)
    )
  end

  @doc "Lists inutilizations of `type`. Options: `company_id:`, `status:`, `limit:`, `cursor:`."
  @spec list_inutilizations(Client.t(), String.t(), keyword()) ::
          {:ok, Common.page()} | {:error, Error.t()}
  def list_inutilizations(client, type, opts \\ []) do
    query = [
      type: type,
      companyId: Keyword.get(opts, :company_id),
      status: Keyword.get(opts, :status),
      limit: Keyword.get(opts, :limit),
      cursor: Keyword.get(opts, :cursor)
    ]

    Transport.list(client, "/invoices/inutilizations", query, :raw)
  end

  @spec inutilization_xml(Client.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, Error.t()}
  def inutilization_xml(client, id, type) do
    Transport.request_raw(client, :get, "/invoices/inutilizations/#{Transport.segment(id)}/xml",
      query: [type: type]
    )
  end
end
