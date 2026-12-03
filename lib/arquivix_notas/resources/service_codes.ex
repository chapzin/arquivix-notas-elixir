defmodule ArquivixNotas.Resources.ServiceCodes do
  @moduledoc """
  Service code suggestion. Preview: `GET /v1/service-codes/suggest` is not in
  the published contract yet; until it is, the API may answer `404`.
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc """
  Suggests national service codes for a description. The answer has
  `"candidatos"` (`"cTribNac"`, `"item_lc116"`, `"descricao"`, `"motivo"`,
  `"confianca"`) and `"aviso_mei"` (or `nil`). Option: `company_id:`.
  """
  @spec suggest(Client.t(), String.t(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def suggest(client, q, opts \\ []) do
    Transport.request(client, :get, "/service-codes/suggest",
      query: [q: q, company_id: Keyword.get(opts, :company_id)]
    )
  end
end
