defmodule ArquivixNotas.Webhooks do
  @moduledoc """
  Webhook signature verification.

  Every delivery carries `X-Arquivix-Timestamp` (Unix seconds of that attempt)
  and `X-Arquivix-Signature-V1: v1=<hex>`, the HMAC-SHA256 of
  `<timestamp>.<raw body>` with your endpoint secret. `verify_signature_v1/5`
  also rejects a timestamp more than 5 minutes away from the clock, so a
  captured request cannot be replayed.

  ## Example

      {:ok, raw_body, conn} = Plug.Conn.read_body(conn)
      [timestamp] = Plug.Conn.get_req_header(conn, "x-arquivix-timestamp")
      [signature] = Plug.Conn.get_req_header(conn, "x-arquivix-signature-v1")

      true = ArquivixNotas.Webhooks.verify_signature_v1(raw_body, timestamp, signature, secret)

  Always verify against the **raw** body, before any JSON parsing or
  re-serialization. Comparison is constant-time (`:crypto.hash_equals/2`).
  """

  @default_tolerance 300

  @doc """
  Verifies `X-Arquivix-Timestamp` and `X-Arquivix-Signature-V1` (`v1=<hex>`).

  Options:

    * `:tolerance` - seconds the timestamp may be away from now (default 300).
    * `:now` - the current Unix time in seconds (default `System.os_time(:second)`).

  Returns `false` for a missing or malformed header, an empty secret, a stale
  timestamp or a mismatch. Comparison is constant-time.
  """
  @spec verify_signature_v1(binary(), String.t() | nil, String.t() | nil, String.t(), keyword()) ::
          boolean()
  def verify_signature_v1(raw_body, timestamp_header, signature_header, secret, opts \\ [])

  def verify_signature_v1(raw_body, timestamp_header, signature_header, secret, opts)
      when is_binary(raw_body) and is_binary(timestamp_header) and is_binary(signature_header) and
             is_binary(secret) and secret != "" do
    timestamp = String.trim(timestamp_header)
    tolerance = Keyword.get(opts, :tolerance, @default_tolerance)
    now = Keyword.get_lazy(opts, :now, fn -> System.os_time(:second) end)

    with true <- Regex.match?(~r/^[0-9]{1,12}$/, timestamp),
         true <- abs(now - String.to_integer(timestamp)) <= tolerance,
         [_, hex] <- Regex.run(~r/^v1=([0-9a-f]{64})$/, String.trim(signature_header)),
         {:ok, received} <- Base.decode16(hex, case: :lower) do
      expected = :crypto.mac(:hmac, :sha256, secret, [timestamp, ".", raw_body])
      :crypto.hash_equals(received, expected)
    else
      _other -> false
    end
  end

  def verify_signature_v1(_raw_body, _timestamp, _signature, _secret, _opts), do: false

  @doc """
  Verifies the previous `X-Arquivix-Signature: sha256=<hex>` header (HMAC of the
  body only).
  """
  @doc deprecated:
         "Use verify_signature_v1/5: X-Arquivix-Signature has no timestamp and is sent only until 2027-06-30"
  @spec verify_signature(binary(), String.t() | nil, String.t()) :: boolean()
  def verify_signature(raw_body, signature_header, secret)
      when is_binary(raw_body) and is_binary(secret) and secret != "" do
    with true <- is_binary(signature_header),
         [_, hex] <- Regex.run(~r/^sha256=([0-9a-f]{64})$/, String.trim(signature_header)),
         {:ok, received} <- Base.decode16(hex, case: :lower) do
      expected = :crypto.mac(:hmac, :sha256, secret, raw_body)
      :crypto.hash_equals(received, expected)
    else
      _other -> false
    end
  end

  def verify_signature(_raw_body, _signature_header, _secret), do: false
end
