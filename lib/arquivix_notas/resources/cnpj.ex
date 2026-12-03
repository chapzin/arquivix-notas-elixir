defmodule ArquivixNotas.Resources.Cnpj do
  @moduledoc """
  Registration data of a CNPJ (`GET /v1/cnpj/:cnpj`).

  Errors use the codes `ERROR_CNPJ_INVALID` and `ERROR_CNPJ_LOOKUP_UNAVAILABLE`.
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc "Looks up legal name, address, situation and Simples/MEI status of a CNPJ (digits)."
  @spec lookup(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def lookup(client, cnpj) do
    Transport.request(client, :get, "/cnpj/#{Transport.segment(cnpj)}")
  end
end
