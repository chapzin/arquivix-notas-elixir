# arquivix_notas (Elixir)

**SDK em Elixir 1.16+ para a API do [Arquivix Notas](https://notas.arquivix.com).** Cadastre empresas, calcule impostos, emita notas, acompanhe por webhook e baixe PDF e XML. English: [README.md](README.md).

Situação: a NFS-e está em produção. NF-e, NFC-e e CT-e funcionam por enquanto só em homologação (teste); a produção vem em breve. Regimes: MEI e Simples Nacional.

Contrato: OpenAPI 0.4.0, 129 operações, cópia em [`spec/openapi.json`](spec/openapi.json). Toda operação tem método, e o teste de cobertura confere. A lista completa de recursos e métodos está no [README.md](README.md).

## Instalação

```bash
def deps do
  [
    {:arquivix_notas, "~> 0.4.0"}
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

## Sugestão de código de serviço (prévia)

`ServiceCodes.suggest` segue a rota `GET /service-codes/suggest`, que ainda não está no contrato publicado; até entrar, a API pode responder `404`.

```elixir
{:ok, s} = ArquivixNotas.Resources.ServiceCodes.suggest(client, "criação de sites", company_id: company_id)
# hd(s["candidatos"])["cTribNac"], ["descricao"], ["confianca"]; s["aviso_mei"] para empresa MEI
```
