defmodule ArquivixNotas.Resources.Devices do
  @moduledoc """
  Phones that get push notices (`/v1/devices`). They belong to a signed-in
  person: called with an API key the API answers `403 ERROR_USER_REQUIRED`.
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc """
  Registers the FCM token of a phone (`POST /v1/devices`). `platform` is
  `"android"` or `"ios"`. Keys: `"id"`, `"platform"`, `"createdAt"`,
  `"updatedAt"`; the token is never answered back.
  """
  @spec register(Client.t(), String.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def register(client, token, platform),
    do:
      Transport.request(client, :post, "/devices",
        json: %{"token" => token, "platform" => platform}
      )

  @doc "Removes a device (`DELETE /v1/devices/:id`, `404 ERROR_DEVICE_NOT_FOUND`). Returns `%{\"deleted\" => true}`."
  @spec delete(Client.t(), String.t()) :: {:ok, map()} | {:error, Error.t()}
  def delete(client, id),
    do: Transport.request(client, :delete, "/devices/#{Transport.segment(id)}")
end
