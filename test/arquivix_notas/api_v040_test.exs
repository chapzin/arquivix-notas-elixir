defmodule ArquivixNotas.ApiV040Test do
  @moduledoc "Request/response behavior of the operations added in API contract 0.4.0."

  use ExUnit.Case, async: true

  import Mox
  import ArquivixNotas.TestHelpers

  alias ArquivixNotas.Resources.{
    Certificates,
    Companies,
    Cte,
    DpsSequence,
    IntegrationOperations,
    Invoices,
    Schedules,
    ServiceCodes
  }

  alias ArquivixNotas.Resources.Webhooks.Deliveries

  setup :verify_on_exit!

  @base "http://localhost:4000/v1"
  @page %{"limit" => 10, "hasMore" => false, "nextCursor" => nil}

  defp header(request, name) do
    case List.keyfind(request.headers, name, 0) do
      {_name, value} -> value
      nil -> nil
    end
  end

  test "revenue_summary sends the year and returns the snake_case map" do
    summary = %{
      "company_id" => "c1",
      "year" => 2026,
      "faturado_ano" => 60_000.5,
      "por_mes" => List.duplicate(5000, 12),
      "faixa" => "atencao",
      "top_clientes" => [%{"nome" => "Maria", "total" => 100}]
    }

    expect_request(json_response(%{"data" => summary}))

    assert {:ok, %{"faixa" => "atencao", "por_mes" => meses}} =
             Companies.revenue_summary(client(), "c1", year: 2026)

    assert length(meses) == 12
    assert assert_request().url == @base <> "/companies/c1/revenue-summary?year=2026"

    expect_request(json_response(%{"data" => %{"faixa" => nil}}))
    assert {:ok, %{"faixa" => nil}} = Companies.revenue_summary(client(), "c1")
    assert assert_request().url == @base <> "/companies/c1/revenue-summary"
  end

  test "dps check and confirm" do
    expect_request(
      json_response(%{"data" => %{"usedNumbers" => [10, 11], "suggestedNext" => 12}})
    )

    assert {:ok, %{"suggestedNext" => 12}} = DpsSequence.check(client(), "c1")
    assert assert_request().url == @base <> "/companies/c1/dps-sequence/check"

    expect_request(json_response(%{"data" => %{"lastNumber" => 11}}))
    assert {:ok, _} = DpsSequence.confirm(client(), "c1", last_number: 11)
    assert Jason.decode!(assert_request().body) == %{"lastNumber" => 11}

    expect_request(json_response(%{"data" => %{"lastNumber" => 11}}))
    assert {:ok, _} = DpsSequence.confirm(client(), "c1")
    assert assert_request().body in [nil, ""]
  end

  test "procurador and cte readiness" do
    expect_request(json_response(%{"data" => %{"available" => true, "companyProxy" => false}}))
    assert {:ok, %{"available" => true}} = Certificates.procurador(client(), "c1")
    assert assert_request().url == @base <> "/companies/c1/certificates/procurador"

    expect_request(json_response(%{"data" => %{"status" => "ready"}}))
    assert {:ok, %{"status" => "ready"}} = Cte.readiness(client(), "c1")
    assert assert_request().url == @base <> "/cte/readiness?companyId=c1"
  end

  test "cte create carries the idempotency key and correct sends the list" do
    expect_request(
      json_response(%{"data" => %{"id" => "t1", "status" => "processing"}}, status: 202)
    )

    assert {:ok, %{"id" => "t1"}} =
             Cte.create(client(), %{"companyId" => "c1"}, idempotency_key: "k9")

    assert header(assert_request(), "idempotency-key") == "k9"

    expect_request(json_response(%{"data" => %{"id" => "t1"}}))
    correction = %{"group" => "ide", "field" => "natOp", "value" => "Frete"}
    assert {:ok, _} = Cte.correct(client(), "t1", [correction])
    request = assert_request()
    assert request.url == @base <> "/cte/t1/correction"
    assert Jason.decode!(request.body) == %{"corrections" => [correction]}
  end

  test "numbering gaps and inutilization" do
    expect_request(json_response(%{"data" => [%{"series" => 1, "start" => 5, "end" => 7}]}))
    assert {:ok, [%{"end" => 7}]} = Invoices.number_gaps(client(), "nfe", company_id: "c1")
    assert assert_request().url == @base <> "/invoices/number-gaps?type=nfe&companyId=c1"

    expect_request(json_response(%{"data" => %{"id" => "n1"}}, status: 202))
    params = %{"type" => "nfe", "companyId" => "c1", "series" => 1, "start" => 5, "end" => 7}
    assert {:ok, _} = Invoices.create_inutilization(client(), params, idempotency_key: "k2")
    request = assert_request()
    assert header(request, "idempotency-key") == "k2"
    assert Jason.decode!(request.body)["start"] == 5
  end

  test "new filters go in the query" do
    expect_request(json_response(%{"data" => [], "pagination" => @page}))
    assert {:ok, _} = Invoices.list(client(), type: "nfce", origin: "api")
    assert assert_request().url == @base <> "/invoices?type=nfce&origin=api"

    expect_request(json_response(%{"data" => [], "pagination" => @page}))
    assert {:ok, _} = Schedules.list(client(), type: "nfe")
    assert assert_request().url == @base <> "/schedules?type=nfe"

    expect_request(json_response(%{"data" => [], "pagination" => @page}))

    assert {:ok, _} =
             Deliveries.list(client(),
               invoice_id: "i1",
               event_type: "nfe.document.authorized",
               status: "failed"
             )

    assert assert_request().url ==
             @base <>
               "/webhooks/deliveries?invoice_id=i1&event_type=nfe.document.authorized&status=failed"
  end

  test "pdf layout and ignore reason" do
    expect_request(
      {:ok, %{status: 200, headers: [{"content-type", "application/pdf"}], body: "pdf"}}
    )

    assert {:ok, _} = Invoices.pdf(client(), "n1", layout: "80mm")
    assert assert_request().url == @base <> "/invoices/n1/pdf?layout=80mm"

    expect_request(json_response(%{"data" => %{"status" => "ignored"}}))
    assert {:ok, _} = IntegrationOperations.ignore(client(), "o1", "duplicada")
    assert Jason.decode!(assert_request().body) == %{"reason" => "duplicada"}
  end

  test "service code suggestion is a preview" do
    data = %{
      "candidatos" => [%{"cTribNac" => "010101", "item_lc116" => "1.01", "confianca" => "alta"}],
      "aviso_mei" => nil
    }

    expect_request(json_response(%{"data" => data}))

    assert {:ok, %{"candidatos" => [%{"cTribNac" => "010101"}]}} =
             ServiceCodes.suggest(client(), "desenvolvimento de sistemas", company_id: "c1")

    assert String.starts_with?(
             assert_request().url,
             @base <> "/service-codes/suggest?q=desenvolvimento"
           )
  end
end
