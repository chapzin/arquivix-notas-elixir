defmodule ArquivixNotas.ContractTest do
  @moduledoc """
  Contract test against a live Arquivix instance.

  Runs only when both `ARQUIVIX_API_KEY` and `ARQUIVIX_BASE_URL` are set; otherwise
  it is excluded (see `test/test_helper.exs`) and reported as excluded.
  """

  use ExUnit.Case, async: false

  alias ArquivixNotas.Resources.Companies
  alias ArquivixNotas.Resources.Health

  @moduletag :contract

  test "reads health and a company page" do
    client = ArquivixNotas.new([])

    assert {:ok, %{"status" => "ok"}} = Health.live(client)

    assert {:ok, page} = Companies.list(client, limit: 1)
    assert page.pagination["limit"] == 1
    assert is_list(page.data)
  end
end
