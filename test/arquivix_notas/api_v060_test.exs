defmodule ArquivixNotas.ApiV060Test do
  @moduledoc "Payment reminder, external NFS-e and push (SDK 0.6.0)."

  use ExUnit.Case, async: true

  import Mox
  import ArquivixNotas.TestHelpers

  alias ArquivixNotas.Error

  alias ArquivixNotas.Resources.{
    Companies,
    Devices,
    ExternalInvoices,
    Invoices,
    NotificationPreferences
  }

  setup :verify_on_exit!

  @base "http://localhost:4000/v1"

  defp error_response(status, code),
    do:
      json_response(
        %{"statusCode" => status, "code" => code, "message" => code, "requestId" => "r1"},
        status: status
      )

  test "payment reminder set and get" do
    reminder = %{
      "enabled" => true,
      "daysAfterIssue" => 5,
      "maxReminders" => 2,
      "replyTo" => nil,
      "enabledAt" => "2026-12-03T12:00:00.000Z",
      "updatedAt" => "2026-12-03T12:00:00.000Z"
    }

    expect_request(json_response(%{"data" => reminder}))
    params = %{"enabled" => true, "daysAfterIssue" => 5, "replyTo" => nil}
    assert {:ok, %{"maxReminders" => 2}} = Companies.set_payment_reminder(client(), "c1", params)
    request = assert_request()
    assert request.method == :put
    assert request.url == @base <> "/companies/c1/payment-reminder"
    assert Jason.decode!(request.body) == params

    expect_request(error_response(422, "ERROR_PAYMENT_REMINDER_DAYS_INVALID"))

    assert {:error, %Error{status: 422, code: "ERROR_PAYMENT_REMINDER_DAYS_INVALID"}} =
             Companies.set_payment_reminder(client(), "c1", %{"daysAfterIssue" => 40})
  end

  test "external invoices list and a read only cancel" do
    note = %{"id" => "x1", "source" => "external", "readOnly" => true, "direction" => "issued"}

    expect_request(
      json_response(%{
        "data" => [note],
        "pagination" => %{"limit" => 50, "hasMore" => false, "nextCursor" => nil}
      })
    )

    assert {:ok, page} = ExternalInvoices.list(client(), direction: "issued", year: 2026)
    assert [%{"readOnly" => true}] = page.data
    url = assert_request().url
    assert url =~ @base <> "/external-invoices?"
    assert url =~ "direction=issued"
    assert url =~ "year=2026"

    expect_request(error_response(409, "ERROR_EXTERNAL_INVOICE_READ_ONLY"))

    assert {:error, %Error{status: 409, code: "ERROR_EXTERNAL_INVOICE_READ_ONLY"}} =
             Invoices.cancel(client(), "x1", "erro na emissao")
  end

  test "overview source and revenue summary origem" do
    overview = %{
      "source" => "all",
      "recentInvoices" => [%{"id" => "x1", "source" => "external", "readOnly" => true}]
    }

    expect_request(json_response(%{"data" => overview}))

    assert {:ok, %{"recentInvoices" => [%{"source" => "external"}]}} =
             Invoices.overview(client(), source: "all")

    assert assert_request().url =~ "source=all"

    summary = %{
      "origem" => "externa",
      "limite_base" => "producao",
      "faturado_por_origem" => %{"arquivix" => 1200, "externa" => 300}
    }

    expect_request(json_response(%{"data" => summary}))

    assert {:ok, %{"faturado_por_origem" => %{"externa" => 300}, "limite_base" => "producao"}} =
             Companies.revenue_summary(client(), "c1", origem: "externa")

    assert assert_request().url =~ "origem=externa"
  end

  test "explained error with the screen to fix" do
    invoice = %{
      "id" => "i1",
      "explainedError" => %{
        "codigo" => "E0014",
        "mensagem_leiga" => "Número já usado",
        "campo" => "numeracao",
        "tela" => "empresa.numeracao",
        "onde_corrigir" => "Na página da empresa, em Numeração",
        "acao" => "falar_com_suporte",
        "reconhecido" => true,
        "mensagem_original" => nil
      }
    }

    expect_request(json_response(%{"data" => invoice}))

    assert {:ok,
            %{
              "explainedError" => %{
                "tela" => "empresa.numeracao",
                "onde_corrigir" => "Na página da empresa, em Numeração",
                "acao" => "falar_com_suporte"
              }
            }} = Invoices.get(client(), "i1")
  end

  test "devices and push preferences need a person" do
    expect_request(error_response(403, "ERROR_USER_REQUIRED"))

    assert {:error, %Error{status: 403, code: "ERROR_USER_REQUIRED"}} =
             Devices.register(client(), "fcm-token", "ios")

    assert Jason.decode!(assert_request().body) == %{"token" => "fcm-token", "platform" => "ios"}

    expect_request(json_response(%{"data" => %{"push" => %{"invoiceViewed" => false}}}))

    assert {:ok, %{"push" => %{"invoiceViewed" => false}}} =
             NotificationPreferences.update(client(), %{"invoiceViewed" => false})

    assert Jason.decode!(assert_request().body) == %{"push" => %{"invoiceViewed" => false}}

    expect_request(json_response(%{"data" => %{"deleted" => true}}))
    assert {:ok, %{"deleted" => true}} = Devices.delete(client(), "d1")
    assert assert_request().url == @base <> "/devices/d1"
  end
end
