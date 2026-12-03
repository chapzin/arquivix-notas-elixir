defmodule ArquivixNotas.Resources.NotificationPreferences do
  @moduledoc """
  Push notices a signed-in person wants (`/v1/notification-preferences`).
  Called with an API key the API answers `403 ERROR_USER_REQUIRED`.
  """

  alias ArquivixNotas.{Client, Error, Transport}

  @doc """
  Returns `%{"push" => %{...}}` with `"invoiceAuthorized"`, `"invoiceRejected"`,
  `"invoiceViewed"`, `"invoicePaid"` and `"dasMeiReminder"`.
  """
  @spec get(Client.t()) :: {:ok, map()} | {:error, Error.t()}
  def get(client), do: Transport.request(client, :get, "/notification-preferences")

  @doc "Changes only the notices given, e.g. `update(client, %{\"invoiceViewed\" => false})`."
  @spec update(Client.t(), map()) :: {:ok, map()} | {:error, Error.t()}
  def update(client, push) when is_map(push),
    do: Transport.request(client, :put, "/notification-preferences", json: %{"push" => push})
end
