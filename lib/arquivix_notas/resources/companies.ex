defmodule ArquivixNotas.Resources.Companies do
  @moduledoc """
  Company management: create, list, iterate, get, update and remove.

      ArquivixNotas.Resources.Companies.create(client, %{
        "legalName" => "Acme Ltda",
        "taxId" => "12345678000199",
        "taxRegime" => "Simples Nacional"
      })
  """

  alias ArquivixNotas.{Client, Error, Transport}
  alias ArquivixNotas.Types.{Common, Company}

  @type list_option :: {:limit, pos_integer()} | {:cursor, String.t()}

  @doc "Creates a company (`POST /v1/companies`)."
  @spec create(Client.t(), Company.create_params()) :: {:ok, map()} | {:error, Error.t()}
  def create(client, params) when is_map(params) do
    Transport.request(client, :post, "/companies", json: params)
  end

  @doc """
  Lists companies (`GET /v1/companies`) with cursor pagination.

  Returns `{:ok, %{data: [map], pagination: map}}`; `pagination` keeps the
  server's camelCase keys (`limit`, `hasMore`, `nextCursor`) unchanged.
  """
  @spec list(Client.t(), [list_option()]) :: {:ok, Common.page()} | {:error, Error.t()}
  def list(client, opts \\ []) do
    Transport.list(client, "/companies", list_query(opts), :raw)
  end

  @doc """
  Lazily iterates every company across pages.

  The first page is fetched eagerly: `{:error, error}` means it failed and
  nothing was produced; `{:ok, stream}` yields companies one by one. A failure
  in a later page raises the `%ArquivixNotas.Error{}` while consuming the stream.
  """
  @spec iterate(Client.t(), [list_option()]) :: {:ok, Enumerable.t()} | {:error, Error.t()}
  def iterate(client, opts \\ []) do
    Transport.paginate(client, "/companies", list_query(opts), :raw)
  end

  @doc "Reads one company (`GET /v1/companies/:id`)."
  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client, id) do
    Transport.request(client, :get, "/companies/#{Transport.segment(id)}")
  end

  @doc "Updates a company (`PATCH /v1/companies/:id`)."
  @spec update(Client.t(), String.t(), Company.update_params()) ::
          {:ok, map()} | {:error, Error.t()}
  def update(client, id, params) when is_map(params) do
    Transport.request(client, :patch, "/companies/#{Transport.segment(id)}", json: params)
  end

  @doc "Deletes a company (`DELETE /v1/companies/:id`); 204 yields `{:ok, nil}`."
  @spec remove(Client.t(), String.t()) :: {:ok, nil} | {:error, Error.t()}
  def remove(client, id) do
    Transport.request(client, :delete, "/companies/#{Transport.segment(id)}")
  end

  defp list_query(opts) do
    [limit: Keyword.get(opts, :limit), cursor: Keyword.get(opts, :cursor)]
  end

  @doc """
  Revenue of the year against the MEI or Simples Nacional limit
  (`GET /v1/companies/:id/revenue-summary`). Option: `year:` (default: the
  current one). Keys: `"faturado_ano"`, `"por_mes"` (12 months),
  `"limite_vigente"`, `"limite_regra"`, `"percentual_usado"`, `"projecao_ano"`,
  `"faixa"` (`"ok"`, `"atencao"`, `"passou"` or `nil`), `"excesso"`
  (`"ate_20"`, `"acima_20"` or `nil`), `"excesso_efeito"` and
  `"aviso_ano_anterior"` (Portuguese text or `nil`; all three are `nil` outside
  the MEI), `"top_clientes"`, `"top_servicos"`, `"origem"` and
  `"faturado_por_origem"` (`"arquivix"`, `"externa"`: year total of each origin).

  Option `origem:` is `"todas"` (default), `"arquivix"` (NFS-e issued here) or
  `"externa"` (issued elsewhere, imported from the national portal). It filters
  `"faturado_ano"`, `"por_mes"` and the tops; the limit fields always add both
  origins. `"limite_base"` is `"producao"`: the limit fields count only
  production (`live`) notes (with a test key they come from the production
  company with the same CNPJ, or count 0).

  `"proximo_das"` is the next DAS-MEI of a MEI: `"vencimento"` (YYYY-MM-DD),
  `"competencia"` (YYYY-MM) and `"adiado_por"` (`"sábado"`, `"domingo"`,
  `"feriado nacional"` or `nil`); `nil` outside the MEI.
  """
  @spec revenue_summary(Client.t(), String.t(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def revenue_summary(client, id, opts \\ []) do
    Transport.request(client, :get, "/companies/#{Transport.segment(id)}/revenue-summary",
      query: [year: Keyword.get(opts, :year), origem: Keyword.get(opts, :origem)]
    )
  end

  @doc """
  Payment reminder of the customers by e-mail
  (`GET /v1/companies/:id/payment-reminder`). Keys: `"enabled"`,
  `"daysAfterIssue"`, `"maxReminders"` (2), `"replyTo"`, `"enabledAt"`,
  `"updatedAt"`.
  """
  @spec get_payment_reminder(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def get_payment_reminder(client, id),
    do: Transport.request(client, :get, "/companies/#{Transport.segment(id)}/payment-reminder")

  @doc """
  Turns the payment reminder on or off (`PUT /v1/companies/:id/payment-reminder`).

  Off by default. When on, the customer of each NFS-e issued from then on gets
  at most 2 e-mails with the Pix QR Code, the copia e cola and the link of the
  note, while it is authorized and not marked paid and the company has a Pix
  key. Params: `"enabled"`, `"daysAfterIssue"` (1 to 30,
  `422 ERROR_PAYMENT_REMINDER_DAYS_INVALID`) and `"replyTo"` (`nil` uses the e-mail
  of the account owner; `422 ERROR_PAYMENT_REMINDER_REPLY_TO_INVALID`).
  """
  @spec set_payment_reminder(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def set_payment_reminder(client, id, params) when is_map(params),
    do:
      Transport.request(client, :put, "/companies/#{Transport.segment(id)}/payment-reminder",
        json: params
      )

  @doc "Pix key of the company (`nil` when it has none). A CPF or phone key comes masked."
  @spec get_pix_key(Client.t(), String.t()) :: {:ok, map() | nil} | {:error, Error.t()}
  def get_pix_key(client, id),
    do: Transport.request(client, :get, "/companies/#{Transport.segment(id)}/pix-key")

  @doc """
  Saves the key printed on the notes as a static Pix (no automatic
  reconciliation). Params: `type` (cpf, cnpj, email, phone, random), `key` and
  `declaredByOwner` (required `true` when the key is not the company CNPJ).
  """
  @spec set_pix_key(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def set_pix_key(client, id, params),
    do:
      Transport.request(client, :put, "/companies/#{Transport.segment(id)}/pix-key", json: params)

  @doc "Removes the Pix key; the notes stop carrying the Pix code."
  @spec delete_pix_key(Client.t(), String.t()) :: {:ok, nil} | {:error, Error.t()}
  def delete_pix_key(client, id),
    do: Transport.request(client, :delete, "/companies/#{Transport.segment(id)}/pix-key")

  @doc "NF-e and NFC-e settings. Option `check` (`sefaz`) asks the SEFAZ again."
  @spec get_nfe_settings(Client.t(), String.t(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def get_nfe_settings(client, id, opts \\ []) do
    Transport.request(client, :get, "/companies/#{Transport.segment(id)}/nfe-settings",
      query: [check: Keyword.get(opts, :check)]
    )
  end

  @doc "Saves the NF-e and NFC-e settings."
  @spec update_nfe_settings(Client.t(), String.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def update_nfe_settings(client, id, params) when is_map(params) do
    Transport.request(client, :put, "/companies/#{Transport.segment(id)}/nfe-settings",
      json: params
    )
  end
end
