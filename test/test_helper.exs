ExUnit.start()

Mox.defmock(ArquivixNotas.MockHTTP, for: ArquivixNotas.HTTP)

contract_enabled? =
  Enum.all?(["ARQUIVIX_API_KEY", "ARQUIVIX_BASE_URL"], fn name ->
    case System.get_env(name) do
      nil -> false
      "" -> false
      _set -> true
    end
  end)

unless contract_enabled? do
  ExUnit.configure(exclude: [:contract])
end
