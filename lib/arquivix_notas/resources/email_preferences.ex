defmodule ArquivixNotas.Resources.EmailPreferences do
  @moduledoc "E-mail preferences of the account (today, the monthly DAS-MEI reminder)."

  alias ArquivixNotas.{Client, Error, Transport}

  @doc "Returns `%{\"dasMeiReminder\" => boolean}`."
  @spec get(Client.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client), do: Transport.request(client, :get, "/email-preferences")

  @doc "Turns the DAS-MEI reminder on or off."
  @spec update(Client.t(), boolean()) :: {:ok, map()} | {:error, Error.t()}
  def update(client, das_mei_reminder) when is_boolean(das_mei_reminder),
    do:
      Transport.request(client, :put, "/email-preferences",
        json: %{"dasMeiReminder" => das_mei_reminder}
      )
end
