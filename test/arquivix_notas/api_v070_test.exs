defmodule ArquivixNotas.ApiV070Test do
  @moduledoc "Due date and reminder per NFS-e, payment filter, Pix unavailable (SDK 0.7.0)."

  use ExUnit.Case, async: true

  import Mox
  import ArquivixNotas.TestHelpers

  alias ArquivixNotas.Error
  alias ArquivixNotas.Resources.Invoices

  setup :verify_on_exit!

  @base "http://localhost:4000/v1"

  defp error_response(status, code),
    do:
      json_response(
        %{"statusCode" => status, "code" => code, "message" => code, "requestId" => "r1"},
        status: status
      )

  test "set_payment_terms sends both keys, also when nil" do
    invoice = %{"id" => "i1", "paymentDueDate" => "2026-12-20", "paymentReminder" => true}
    expect_request(json_response(%{"data" => invoice}))

    assert {:ok, %{"paymentDueDate" => "2026-12-20", "paymentReminder" => true}} =
             Invoices.set_payment_terms(client(), "i1", "2026-12-20", true)

    request = assert_request()
    assert request.method == :put
    assert request.url == @base <> "/invoices/i1/payment-terms"
    assert Jason.decode!(request.body) == %{"dueDate" => "2026-12-20", "reminder" => true}

    expect_request(json_response(%{"data" => %{"id" => "i1", "paymentDueDate" => nil}}))
    assert {:ok, _} = Invoices.set_payment_terms(client(), "i1", nil, nil)
    assert Jason.decode!(assert_request().body) == %{"dueDate" => nil, "reminder" => nil}
  end

  test "set_payment_terms errors" do
    for {status, code} <- [
          {409, "ERROR_INVOICE_NOT_PAYABLE"},
          {422, "ERROR_PAYMENT_DUE_DATE_INVALID"}
        ] do
      expect_request(error_response(status, code))

      assert {:error, %Error{status: ^status, code: ^code}} =
               Invoices.set_payment_terms(client(), "i1", "2026-12-20", nil)

      assert_request()
    end
  end

  test "list payment filter" do
    expect_request(
      json_response(%{
        "data" => [],
        "pagination" => %{"limit" => 20, "hasMore" => false, "nextCursor" => nil}
      })
    )

    assert {:ok, _} = Invoices.list(client(), payment: "receivable")
    assert assert_request().url =~ "payment=receivable"
  end

  test "pix unavailable" do
    pix = %{
      "invoiceId" => "i1",
      "copiaECola" => nil,
      "amount" => nil,
      "unavailable" => %{
        "code" => "ISS_WITHHELD_WITHOUT_AMOUNT",
        "message" => "ISS retido sem o valor."
      }
    }

    expect_request(json_response(%{"data" => pix}))

    assert {:ok, %{"unavailable" => %{"code" => "ISS_WITHHELD_WITHOUT_AMOUNT"}}} =
             Invoices.pix(client(), "i1")

    assert_request()
  end
end
