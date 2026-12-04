defmodule ArquivixNotas.ApiV080Test do
  @moduledoc "A payment marks the invoice as paid, payments without an invoice and the pick of the invoice (SDK 0.8.0)."

  use ExUnit.Case, async: true

  import Mox
  import ArquivixNotas.TestHelpers

  alias ArquivixNotas.Error

  alias ArquivixNotas.Resources.{
    IntegrationConnections,
    IntegrationOperations,
    IntegrationPayments
  }

  setup :verify_on_exit!

  @base "http://localhost:4000/v1"

  @operation %{
    "id" => "op1",
    "amountCents" => 100_000,
    "commercialState" => "paid",
    "fiscalStatus" => "none",
    "operationKey" => "asaas:pay_1"
  }

  test "update sends issueOnPayment and reads credentialHints" do
    conn = %{
      "id" => "c1",
      "issueOnPayment" => false,
      "credentialHints" => %{"access_token" => "WXYZ", "webhookToken" => nil}
    }

    expect_request(json_response(%{"data" => conn}))

    assert {:ok, %{"issueOnPayment" => false, "credentialHints" => %{"webhookToken" => nil}}} =
             IntegrationConnections.update(client(), "c1", false)

    request = assert_request()
    assert request.method == :patch
    assert request.url == @base <> "/integrations/connections/c1"
    assert Jason.decode!(request.body) == %{"issueOnPayment" => false}
  end

  test "issuing on payment in live is locked" do
    code = "ERROR_INTEGRATION_ISSUE_ON_PAYMENT_LOCKED"

    expect_request(
      json_response(%{"statusCode" => 409, "code" => code, "message" => code}, status: 409)
    )

    assert {:error, %Error{status: 409, code: ^code}} =
             IntegrationConnections.update(client(), "c1", true)

    assert_request()
  end

  test "create passes issueOnPayment" do
    expect_request(
      json_response(%{"data" => %{"connection" => %{"id" => "c1"}, "secrets" => %{}}})
    )

    params = %{
      "provider" => "asaas",
      "companyId" => "co",
      "credentials" => %{"access_token" => "x"},
      "issueOnPayment" => true
    }

    assert {:ok, _} = IntegrationConnections.create(client(), params)
    assert Jason.decode!(assert_request().body)["issueOnPayment"] == true
  end

  test "list_unmatched sends filters and returns candidates" do
    row =
      Map.merge(@operation, %{
        "paymentMatch" => "ambiguous",
        "paidInvoiceId" => nil,
        "candidates" => [
          %{
            "invoiceId" => "a",
            "nfseNumber" => "7",
            "amountCents" => 100_000,
            "issuedAt" => "2026-12-01T00:00:00Z",
            "paidAt" => nil
          }
        ]
      })

    expect_request(json_response(%{"data" => [row]}))

    assert {:ok, [%{"paymentMatch" => "ambiguous", "candidates" => [%{"invoiceId" => "a"}]}]} =
             IntegrationPayments.list_unmatched(client(), environment: "test", limit: 10)

    url = assert_request().url
    assert url =~ @base <> "/integrations/payments/unmatched?"
    assert url =~ "environment=test"
    assert url =~ "limit=10"
  end

  test "match_payment sends the invoice and an unknown paymentMatch passes through" do
    done = Map.merge(@operation, %{"paymentMatch" => "matched", "paidInvoiceId" => "b"})
    expect_request(json_response(%{"data" => done}))

    assert {:ok, %{"paymentMatch" => "matched", "paidInvoiceId" => "b"}} =
             IntegrationOperations.match_payment(client(), "op1", "b")

    request = assert_request()
    assert request.method == :post
    assert request.url == @base <> "/integrations/operations/op1/match"
    assert Jason.decode!(request.body) == %{"invoiceId" => "b"}

    expect_request(
      json_response(%{"data" => Map.put(@operation, "paymentMatch", "future_state")})
    )

    assert {:ok, %{"paymentMatch" => "future_state"}} =
             IntegrationOperations.match_payment(client(), "op1", "b")

    assert_request()
  end
end
