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

  defp revenue_summary(overrides) do
    Map.merge(
      %{
        "company_id" => "c1",
        "year" => 2026,
        "regime" => "MEI",
        "faturado_ano" => 64_800,
        "por_mes" => List.duplicate(5400, 12),
        "limite_vigente" => 81_000,
        "limite_regra" => "MEI: R$ 81.000,00",
        "percentual_usado" => 80,
        "projecao_ano" => 64_800,
        "faixa" => "atencao",
        "excesso" => nil,
        "excesso_efeito" => nil,
        "aviso_ano_anterior" => nil,
        "top_clientes" => [],
        "top_servicos" => []
      },
      overrides
    )
  end

  test "revenue summary of a MEI above the limit carries the excess" do
    efeito =
      "Acima de 20% do limite: a empresa deixa de ser MEI desde 1º de janeiro (LC 123/2006, art. 18-A, §7º, III)."

    aviso =
      "Em 2025 o faturamento passou do limite do MEI: a empresa pode não ser mais MEI em 2026."

    body =
      revenue_summary(%{
        "faturado_ano" => 102_000,
        "percentual_usado" => 125.93,
        "faixa" => "passou",
        "excesso" => "acima_20",
        "excesso_efeito" => efeito,
        "aviso_ano_anterior" => aviso
      })

    expect_request(json_response(%{"data" => body}))

    assert {:ok,
            %{
              "excesso" => "acima_20",
              "excesso_efeito" => ^efeito,
              "aviso_ano_anterior" => ^aviso
            }} =
             Companies.revenue_summary(client(), "c1", year: 2026)
  end

  test "revenue summary outside the MEI has no excess" do
    body =
      revenue_summary(%{
        "regime" => "Simples Nacional",
        "limite_vigente" => 4_800_000,
        "percentual_usado" => 1.35,
        "faixa" => "ok"
      })

    expect_request(json_response(%{"data" => body}))

    assert {:ok,
            %{
              "regime" => "Simples Nacional",
              "excesso" => nil,
              "excesso_efeito" => nil,
              "aviso_ano_anterior" => nil
            }} = Companies.revenue_summary(client(), "c1")
  end

  test "revenue summary of a MEI carries the next DAS" do
    das = %{"vencimento" => "2026-12-21", "competencia" => "2026-11", "adiado_por" => "domingo"}
    expect_request(json_response(%{"data" => revenue_summary(%{"proximo_das" => das})}))

    assert {:ok, %{"proximo_das" => ^das}} = Companies.revenue_summary(client(), "c1")
  end

  test "revenue summary outside the MEI has no next DAS" do
    body = revenue_summary(%{"regime" => "Lucro Presumido", "proximo_das" => nil})
    expect_request(json_response(%{"data" => body}))

    assert {:ok, %{"proximo_das" => nil}} = Companies.revenue_summary(client(), "c1")
  end
end
