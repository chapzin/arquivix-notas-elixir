# arquivix_notas (Elixir)

**SDK em Elixir 1.16+ para a API do [Arquivix Notas](https://notas.arquivix.com).** Cadastre empresas, calcule impostos, emita notas, acompanhe por webhook e baixe PDF e XML. English: [README.md](README.md).

Situação: a NFS-e está em produção. NF-e, NFC-e e CT-e funcionam por enquanto só em homologação (teste); a produção vem em breve. Regimes: MEI e Simples Nacional. Pix: estático pela chave da empresa, sem conciliação automática; a nota é marcada como paga à mão.

Contrato: OpenAPI 0.4.0, 138 operações, cópia em [`spec/openapi.json`](spec/openapi.json). Toda operação tem método, e o teste de cobertura confere. A lista completa de recursos e métodos está no [README.md](README.md).

## Instalação

```bash
def deps do
  [
    {:arquivix_notas, "~> 0.5.0"}
  ]
end
```

## Primeiros passos

Comece com uma chave `arquivix_test_...`: as notas emitidas com ela não têm valor fiscal.

```elixir
client = ArquivixNotas.new(api_key: "arquivix_test_...")  # ou ARQUIVIX_API_KEY

{:ok, page} = ArquivixNotas.Resources.Companies.list(client, limit: 10)
```

## Faturamento do ano e limite do MEI

```elixir
{:ok, resumo} = ArquivixNotas.Resources.Companies.revenue_summary(client, company_id, year: 2026)
# resumo["faturado_ano"], resumo["limite_vigente"], resumo["percentual_usado"],
# resumo["faixa"] ("ok", "atencao", "passou" or nil), resumo["por_mes"] (12 meses)
# resumo["excesso"] ("ate_20", "acima_20" ou nil), resumo["excesso_efeito"], resumo["aviso_ano_anterior"] (MEI acima do limite; os três nulos fora do MEI)
```

Soma as NFS-e autorizadas do ano pela data de competência e compara com o limite do regime. Sem o ano, usa o ano corrente. `faixa` vale `ok`, `atencao` (a partir de 80% do limite), `passou` ou nulo quando não há limite.

## NF-e, NFC-e e CT-e (homologação)

```elixir
alias ArquivixNotas.Resources.{Companies, Cte, Invoices}

Companies.get_nfe_settings(client, company_id, check: "sefaz")
Invoices.validate(client, nfe_body, include_xml: true)  # simulação, nada é emitido
Invoices.create(client, nfe_body, idempotency_key: "pedido-1")
Invoices.number_gaps(client, "nfe", company_id: company_id)
Cte.readiness(client, company_id)
```

Uma chave de produção recebe `NFE_PRODUCTION_DISABLED` enquanto a produção não for liberada.

## Sugestão de código de serviço

`ServiceCodes.suggest` (`GET /service-codes/suggest`) sugere códigos nacionais de serviço (cTribNac) para uma descrição em palavras do dia a dia.

```elixir
{:ok, s} = ArquivixNotas.Resources.ServiceCodes.suggest(client, "criação de sites", company_id: company_id)
# hd(s["candidatos"])["cTribNac"], ["descricao"], ["confianca"]; s["aviso_mei"] para empresa MEI
```

## Receber por Pix

Cadastre a chave Pix da empresa uma vez: toda nota autorizada passa a levar um Pix estático (BR Code) do valor líquido. O Pix é estático, pela chave da empresa: não há conciliação automática, e a nota é marcada como paga à mão. Chave que não é o CNPJ da empresa exige `declaredByOwner: true`.

```elixir
alias ArquivixNotas.Resources.{Companies, Invoices}
{:ok, _key} = Companies.set_pix_key(client, empresa_id, %{"type" => "cnpj", "key" => "12345678000195"})
{:ok, %{"copiaECola" => code, "amount" => amount}} = Invoices.pix(client, nota_id)
{:ok, _invoice} = Invoices.mark_paid(client, nota_id) # paidAt; unmark_paid undoes it
```

## Preferências de e-mail

```elixir
{:ok, _} = ArquivixNotas.Resources.EmailPreferences.update(client, false)
```
