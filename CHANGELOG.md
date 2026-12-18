# Changelog

All notable changes to `arquivix_notas` are documented here.

## Unreleased

### Docs

- README (en/pt-BR), AI agents (MCP) section: 24 tools now return a preview with `confirmation_token` first; `schedule_update`, `schedule_cancel`, `nfe_correct` and `nfe_settings_update` joined the list. Another token or changed arguments return `CONFIRMATION_INVALID`. Third-party text in MCP results is listed in `_meta["arquivix/untrusted_fields"]`; treat it as data. MCP-only change: REST contract and SDK code unchanged.
- README (en/pt-BR): "First invoice in 5 steps" block for MCP agents. Call `company_fiscal_status` first and follow its new `next_step` (`{ code, message, tools }`, `null` only when nothing is pending; codes `company_blocked`, `company_setup_incomplete`, `certificate_missing`, `certificate_expired`, `invoice_in_review`, `service_code_missing`, `ready_first_invoice`; not in `company_list`/`company_get`; NFS-e only). Also fixes a missing comma in the confirmation paragraph.

## 0.9.0 (2026-12-17)

REST contract unchanged (0.8.0, 150 operations).

### Added

- Webhook signature with timestamp, `ArquivixNotas.Webhooks.verify_signature_v1/5` (options `:tolerance`, `:now`). The verifier checks `X-Arquivix-Timestamp` and `X-Arquivix-Signature-V1: v1=<hex>`, the HMAC-SHA256 of `<timestamp>.<raw body>`. It rejects a timestamp more than 5 minutes (300 s, adjustable) away from the clock in either direction, a header outside `v1=` + 64 lowercase hex, and compares in constant time. Tested with the shared vector (`whsec_test_123`, timestamp `1797528000`).

### Deprecated

- `ArquivixNotas.Webhooks.verify_signature/3` (`@doc deprecated:`): `X-Arquivix-Signature: sha256=<hex>` signs the body only, with no timestamp, so it does not stop replays. The API keeps sending it until 2027-06-30; move to the v1 verifier.

### Docs

- README (en and pt-BR): the AI agents (MCP) section now covers the three ways to connect: sign in with the account (OAuth), the API key in the `Authorization: Bearer` or `X-API-Key` header (never in the URL; start with the test key) and the local program `npx -y arquivix-notas-mcp`. Server name `arquivix`; config for each assistant at <https://notas.arquivix.com/en/connect>.
- README (en and pt-BR): the AI agents (MCP) section now says the agent confirms an action with `confirm: true` plus the `confirmation_token` from the preview, after the person's yes (MCP server change of 2026-12-17; REST contract 0.8.0 and types unchanged).
- README (en and pt-BR): the webhook verification example uses the v1 verifier; the pt-BR README gains that section.

## 0.8.0 (2026-12-04)

Follows the public API contract of `spec/openapi.json` (150 operations; `info.version` 0.8.0). Every change is additive.

### Added

- `IntegrationConnections.update(client, id, issue_on_payment)` (`PATCH /integrations/connections/{id}`): `false` (the default for a new connection) marks as paid the authorized NFS-e already issued and never issues; `true` issues an invoice per paid sale. Turning it on in live answers `409 ERROR_INTEGRATION_ISSUE_ON_PAYMENT_LOCKED` (Test only for now, Production coming soon). `IntegrationConnections.create/2` takes `"issueOnPayment"` too.
- Connections carry `"issueOnPayment"` and `"credentialHints"` (last 4 characters of each secret you gave, `nil` when shorter than 12; a secret is never returned whole).
- Operations carry `"paymentMatch"` (`matched`, `already_paid`, `ambiguous`, `unmatched`, `undone` or `nil`; an open string) and `"paidInvoiceId"`.
- `IntegrationPayments.list_unmatched(client, environment:, limit:)` (`GET /integrations/payments/unmatched`): payments that marked no invoice, each with `"candidates"` (`invoiceId`, `nfseNumber`, `amountCents`, `issuedAt`, `paidAt`).
- `IntegrationOperations.match_payment(client, id, invoice_id)` (`POST /integrations/operations/{id}/match`). Errors `409 ERROR_PAYMENT_NOT_PENDING`, `ERROR_PAYMENT_INVOICE_INVALID`, `ERROR_PAYMENT_INVOICE_ALREADY_PAID`; `resolve` and `complete_customer` of a payment answer `409 ERROR_OPERATION_IS_PAYMENT`.

### Changed

- `spec/openapi.json` follows the API contract 0.8.0.

## 0.7.0 (2026-12-04)

Follows the public API contract of `spec/openapi.json` (147 operations; `info.version` 0.7.0). Every change is additive.

### Added

- Due date and reminder per NFS-e: `Invoices.set_payment_terms/4` (`client, id, due_date, reminder`) returns the invoice map (`PUT /invoices/{id}/payment-terms`, body `{dueDate, reminder}`, both required and nullable: null removes the date or follows the company reminder). Errors `409 ERROR_INVOICE_NOT_PAYABLE` and `422 ERROR_PAYMENT_DUE_DATE_INVALID`.
- `Types.Invoice` lists `viewedAt`, `paidAt`, `paymentDueDate` (YYYY-MM-DD) and `paymentReminder` (true, false or nil).
- `Invoices.list/2` and `iterate/2` take `payment:` (`"receivable"`, `"viewed"`, `"paid"`; NFS-e only); `overview/2` counts `"receivable"`.
- `Invoices.pix/2` documents `"unavailable"` (`"code"`, `"message"`): why a note goes without a Pix when the amount the customer pays is in doubt.
- INSS withholding of the service tax profiles (Simples Nacional Anexo IV): `inssWithholding`, `inssWithholdingService` and `inssWithholdingWaiver` travel in the profile maps, unchanged.
- `Companies.revenue_summary/3` documents `"proximo_das"`: the next DAS-MEI of a MEI (`"vencimento"` YYYY-MM-DD, `"competencia"` YYYY-MM, `"adiado_por"` `"sábado"` | `"domingo"` | `"feriado nacional"` | `nil`). `nil` outside the MEI.

### Changed

- The vendored contract follows the API again (`info.version` 0.7.0, 147 operations): `MunicipalityAgreement` status may be `no_national_issuer` (the municipality is not set up for the national issuers, E0039), and the descriptions of the calculation `pendencias` and of the agreement status were updated. The SDK keeps any status it does not know yet as it came. The contract notes `spec/CHANGELOG.md` and `spec/README.md` were added.

### Docs

- README: "AI agents (MCP)" section with the one-line connection for Claude Code and Cursor, a sample prompt and the link to the prompt recipes.

## 0.6.0 (2026-12-03)

Follows the public API contract of `spec/openapi.json` (146 operations; `info.version` 0.6.0). Every change is additive.

### Added

- `companies.revenue_summary` answers `limite_base` (`"producao"`): the limit fields count only production (`live`) notes.
- `explainedError` of an invoice carries `tela` (panel screen to fix it) and `onde_corrigir`; `acao` may be `falar_com_suporte`.
- Payment reminder: `Companies.get_payment_reminder/2` and `set_payment_reminder/3` (`/companies/{id}/payment-reminder`). Errors `ERROR_PAYMENT_REMINDER_DAYS_INVALID` and `ERROR_PAYMENT_REMINDER_REPLY_TO_INVALID`.
- NFS-e issued elsewhere, read only: `ExternalInvoices.list`, `iterate` and `get` (`/external-invoices`). Cancelling or replacing one answers `409 ERROR_EXTERNAL_INVOICE_READ_ONLY`.
- `Invoices.overview/2` takes `source:` (`arquivix`, `all`, `external`); the answer brings `"source"`.
- `Companies.revenue_summary/3` takes `origem:` (`todas`, `arquivix`, `externa`); the answer brings `"origem"` and `"faturado_por_origem"`.
- Push: `Devices.register/3` and `delete/2` (`/devices`), `NotificationPreferences.get/1` and `update/2` (`/notification-preferences`). A signed-in person only: an API key answers `403 ERROR_USER_REQUIRED`.

## 0.5.0 (2026-12-03)

Follows the public API contract of `spec/openapi.json` (138 operations, 51 webhook events; `info.version` 0.5.0).

### Added

- Revenue summary: `excesso` (`ate_20`, `acima_20` or null), `excesso_efeito` and `aviso_ano_anterior` (Portuguese text or null) for a MEI above the limit (LC 123/2006, art. 18-A, §7º); all three are null outside the MEI.
- Pix, static by the company key, with no automatic reconciliation (a note is marked paid by hand): `Companies.get_pix_key|set_pix_key|delete_pix_key` (`/companies/{id}/pix-key`), `Invoices.pix|mark_paid|unmark_paid` (`GET /invoices/{id}/pix`, `POST` and `DELETE /invoices/{id}/paid`).
- E-mail preferences (`GET`/`PUT /email-preferences`, `dasMeiReminder`): `EmailPreferences.get|update`.
- Invoice fields: maps keep `viewedAt`, `paidAt`, `explainedError` and `pendencias` as the API sends them.
- Webhook event `nfse.invoice.viewed`.

### Changed

- `ServiceCodes.suggest` is part of the contract now; it is no longer a preview.

## 0.4.0

Follows the API contract 0.4.0 (129 operations, `spec/openapi.json`).

### Added

- `Companies.revenue_summary(client, id, year: 2026)` (`companies_revenueSummary`): revenue of the year against the MEI or Simples Nacional limit.
- NF-e and NFC-e (homologação): `Companies.get_nfe_settings/update_nfe_settings`, `Invoices.validate`, `get_by_external_id`, `resubmit`, `correct`, `discard`, `sync`, `event_xml`, `pdf(client, id, layout: ...)`, `numbering`, `number_gaps`, `create_inutilization`, `list_inutilizations`, `inutilization_xml`.
- CT-e (homologação): `ArquivixNotas.Resources.Cte` with readiness, create, list, iterate, get, resubmit, cancel, correct, discard, sync, events, event_xml, pdf and xml.
- `Certificates.procurador`, `DpsSequence.check/confirm`, `IntegrationOperations.list_pending/get/ignore/resolve`.
- New filters: `type` and `origin` on invoices, `type` on schedules and schedule runs, `kind` on service favorites, `invoice_id`, `document_id`, `event_type` and `status` on webhook deliveries.
- `ArquivixNotas.Webhook` lists the 50 events of the contract.
- Preview: `ArquivixNotas.Resources.ServiceCodes.suggest(client, q, company_id: ...)` (`GET /service-codes/suggest`), outside the coverage table until it enters the published contract.
- README.pt-BR.md.

## 0.3.0

Follows the public API contract 0.3.0 (`spec/openapi.json`): all 94 operations are covered, and
`test/arquivix_notas/openapi_coverage_test.exs` fails when the contract has an operation the SDK lacks.
(The version jumps from 0.2.0 to 0.3.0 so the SDK number follows the contract number.)

### Contract corrections

- New public operations `plans_list` (`GET /plans`) and `plans_get` (`GET /plans/{slug}`): no API
  key needed; `Plans.list/2` and `Plans.get/3` accept `cycle:` (`monthly` or `annual`) and return `PlanPrice`.
- `InvoicePackage.summary/3`: `total` is a decimal string (`"1234.50"`), not a number.
- Nullable fields: company `tradeName`, `address*`, `municipalReg`, `defaultServiceCode` and tax rates;
  invoice `emailStatus`, `lastEmailStatus`, `cancellationReason`, `portalFlag`; `Invoices.calculate/2`
  `classification`, `applicability`, `calculation`. `nfseNumber`, `dpsNumber` and `DpsSequence.lastNumber` are int64.
- `Invoices.create_batch/3`: `results[].error.details` is a list of issues or an object.
- `Invoices.send_email/3` and `Imports.emit/3` send no body when there are no params.
- `Companies.update/3`: `taxId` is no longer accepted (the CNPJ is immutable).
- `Billing.plan/1`: `stripe_subscription` is a boolean; `pix_subscription` is an object or `null`.

### Breaking

- **Plan slugs** `developer`, `growth`, `scale` and `volume` are gone. They are now `free`,
  `solo`, `equipe`, `empresa` and `escala`. Treat the slug as an open string.
- **`Invoices.create/3` with `"options" => %{"type" => "SCHEDULE"}`** no longer answers with an invoice:
  `{:ok, data}` is a schedule (snake_case fields). `"RECURRING"` (with `"recurrence"`) is new and
  answers the same way. Follow the schedule with `Schedules`.
- **`Credits.balance/1`**: `overageUnits` and `overageAmountCents` were removed; `planRemaining` and
  `avulsoBalance` were added, and `balance` now includes the loose notes.
- **`Billing.plan/1`**: `usage.overage_units` and `usage.overage_amount_cents` were removed;
  `usage.avulso_balance`, `subscription.stripe_portal_available`, `stripe_subscription` and
  `pix_subscription` were added. A workspace without a plan answers `404` with `ERROR_NO_PLAN_ASSIGNED`.
- **Credits purchase preview** is now `Credits.preview_purchase/2` (`GET /credits/purchase/preview?units=N`);
  the old `POST` only answered `410`.
- **Webhook events**: 12 types (`nfse.invoice.taker_rejected` is new). A test key can no longer reach
  live webhooks (webhooks are tied to the key's environment), and URLs that resolve to private
  networks are refused.
- Invoice fields follow the contract: `documentsReadyAt`, `documentsStatus`, `emailStatus`, `stage`,
  `lastEmailStatus` (not `documentsReady`/`lastEmail`); new `substitutesInvoiceId`,
  `substitutionDescription` and `portalFlag`.

### Added

- New resources: `Customers` (`search`, `iterate`, `get`, `update`, `remove`), `Cnpj.lookup/2`,
  `ServiceFavorites`, `AccountantPackage` (`get`, `update`, `send`, `list_sends`), `InvoicePackage`
  (`summary`, ZIP `download`), `Schedules` (`list`, `iterate`, `get`, `update`, `pause`, `resume`,
  `cancel`, `list_runs`, `iterate_runs`), `Imports` (multipart `start`, `list`, `get`, `emit`,
  `list_rows`, `iterate_rows`, `update_row`, `discard`, `download_template`, `download_errors`),
  `FiscalProfiles`, `ServiceTaxProfiles`, `DpsSequence`, `FiscalPortal.status/1`, `Integrations`,
  `IntegrationConnections` and `IntegrationOperations`.
- `Invoices.substitute/4`, `Invoices.overview/2`, `Invoices.review/3`, the `customer_tax_id:` list filter
  and the `email:` option of `Invoices.send_email/3`.
- `Credits.preview_purchase/2`.
- `ArquivixNotas.Multipart` (shared multipart builder), `Types.Schedule`, `Types.Credits.PurchasePreview`.
- A `User-Agent: arquivix-notas-elixir/<version>` header on every request.
- Requests accept `PUT`.

### Changed

- CI checks formatting and also runs Elixir 1.18.
- Plan docs and the `Types` docs follow the new contract.

## 0.1.1

### Fixed

- Resources and list items are read straight from `data`: `Invoices.create/3`, `Invoices.get/2`
  and the invoice, event, plan and history lists no longer return `nil` items (the SDK looked for a
  `props` wrapper the API does not send).
- Type docs follow the API: optional customer and `service.code`, `discount`, `options.type`,
  `sendMunicipalReg`, `defaultServiceCode`, `scheduledFor`, `monthlyCreditAllowance`, the real
  credit transaction fields and `reason` on the quota status.
- `Types.Webhook.events/0` lists `nfse.invoice.fiscal_discrepancy` and no longer `webhook.test`, which
  cannot be subscribed.

### Added

- `Invoices.calculate/2` (pre-emission tax estimate) and `ArquivixNotas.Resources.Plans` (public catalog).

## Unreleased

### Added

- `Invoices.create_batch/2` (`POST /v1/invoices/batches`, 1 to 50 items, per-item `idempotencyKey`).
- `Invoices.cancel/4` (`POST /v1/invoices/:id/cancel`), the `cancelling`/`cancelled` statuses and the
  `cancellation*` fields on the invoice.
- `deduction` on invoice params; `discount` and `deduction` on the invoice.
- `simplesRate` and `simplesIssRate` on company params.
- `Types.Webhook.events/0` lists 11 events (adds `nfse.invoice.cancelled` and
  `nfse.invoice.cancellation_rejected`).

### Changed

- Only `MEI` and `Simples Nacional` are documented as tax regimes (the API rejects the others).

### Contract changes

Cross-SDK contract changes (new/removed operations, envelope or error-code
changes) are synced from `arquivix-notas-node`, which is the source of truth. This
section records them per release; see the shared design spec for the process.

### Added

- Initial release: 28 API-key operations plus 2 public health checks.
- Envelope unwrapping (`data` / `none`), `204 -> nil`.
- Result-style `{:ok, data} | {:error, %ArquivixNotas.Error{}}`.
- `iterate` streams with eager first page (`{:error, ...}` on first-page
  failure).
- `ArquivixNotas.Webhooks.verify_signature/3` (HMAC-SHA256, constant-time).
