defmodule ArquivixNotas.ApiV050Test do
  @moduledoc "Pix, payment marking and e-mail preferences (SDK 0.5.0)."

  use ExUnit.Case, async: true

  import Mox
  import ArquivixNotas.TestHelpers

  alias ArquivixNotas.Resources.{Companies, EmailPreferences, Invoices}

  setup :verify_on_exit!

  @base "http://localhost:4000/v1"

  test "pix key get, set and delete" do
    expect_request(json_response(%{"data" => nil}))
    assert {:ok, nil} = Companies.get_pix_key(client(), "c1")
    assert assert_request().url == @base <> "/companies/c1/pix-key"

    key = %{"type" => "email", "key" => "pix@exemplo.com", "matchesCompanyTaxId" => false}
    expect_request(json_response(%{"data" => key}))
    params = %{"type" => "email", "key" => "pix@exemplo.com", "declaredByOwner" => true}

    assert {:ok, %{"matchesCompanyTaxId" => false}} =
             Companies.set_pix_key(client(), "c1", params)

    request = assert_request()
    assert request.method == :put
    assert Jason.decode!(request.body) == params

    expect_request(json_response(%{"data" => nil}))
    assert {:ok, nil} = Companies.delete_pix_key(client(), "c1")
    assert assert_request().method == :delete
  end

  test "invoice pix and paid marking" do
    expect_request(json_response(%{"data" => %{"copiaECola" => "000201", "amount" => 150.5}}))
    assert {:ok, %{"amount" => 150.5}} = Invoices.pix(client(), "i1")
    assert assert_request().url == @base <> "/invoices/i1/pix"

    expect_request(
      json_response(%{"data" => %{"id" => "i1", "paidAt" => "2026-12-02T10:00:00Z"}})
    )

    assert {:ok, %{"paidAt" => "2026-12-02T10:00:00Z"}} = Invoices.mark_paid(client(), "i1")
    request = assert_request()
    assert request.method == :post
    assert request.url == @base <> "/invoices/i1/paid"

    expect_request(json_response(%{"data" => %{"id" => "i1", "paidAt" => nil}}))
    assert {:ok, %{"paidAt" => nil}} = Invoices.unmark_paid(client(), "i1")
    assert assert_request().method == :delete
  end

  test "email preferences" do
    expect_request(json_response(%{"data" => %{"dasMeiReminder" => true}}))
    assert {:ok, %{"dasMeiReminder" => true}} = EmailPreferences.get(client())
    assert assert_request().url == @base <> "/email-preferences"

    expect_request(json_response(%{"data" => %{"dasMeiReminder" => false}}))
    assert {:ok, %{"dasMeiReminder" => false}} = EmailPreferences.update(client(), false)
    request = assert_request()
    assert request.method == :put
    assert Jason.decode!(request.body) == %{"dasMeiReminder" => false}
  end
end
