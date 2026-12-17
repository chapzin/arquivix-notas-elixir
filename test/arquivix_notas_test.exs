defmodule ArquivixNotasTest do
  use ExUnit.Case, async: true

  alias ArquivixNotas.Types.Webhook

  test "exposes the package version" do
    assert ArquivixNotas.version() == "0.9.0"
  end

  test "new/1 builds a configured client" do
    client = ArquivixNotas.new(api_key: "arquivix_test_" <> String.duplicate("a", 40))

    assert %ArquivixNotas.Client{} = client
    assert client.base_url == "https://api-notas.arquivix.com"
  end

  test "webhook events are the canonical 12" do
    events = Webhook.events()

    assert is_list(events)
    assert length(events) == 51
    assert Enum.all?(events, &is_binary/1)
    assert "nfse.invoice.fiscal_discrepancy" in events
    assert "nfse.invoice.cancelled" in events
    assert "nfse.invoice.cancellation_rejected" in events
    refute "webhook.test" in events
    assert "nfse.invoice.authorized" in events

    # function_exported?/3 returns false for modules that are compiled but not
    # yet loaded, so load it explicitly instead of relying on test order.
    Code.ensure_loaded!(ArquivixNotas.Webhooks)
    assert function_exported?(ArquivixNotas.Webhooks, :verify_signature, 3)
    assert function_exported?(ArquivixNotas.Webhooks, :verify_signature_v1, 5)
  end

  test "resource surface matches the shared contract exactly" do
    assert public_functions(ArquivixNotas.Resources.Companies) ==
             [
               create: 2,
               delete_pix_key: 2,
               get: 2,
               get_nfe_settings: 2,
               get_nfe_settings: 3,
               get_payment_reminder: 2,
               get_pix_key: 2,
               iterate: 1,
               iterate: 2,
               list: 1,
               list: 2,
               remove: 2,
               revenue_summary: 2,
               revenue_summary: 3,
               set_payment_reminder: 3,
               set_pix_key: 3,
               update: 3,
               update_nfe_settings: 3
             ]

    assert public_functions(ArquivixNotas.Resources.ExternalInvoices) ==
             [get: 2, iterate: 1, iterate: 2, list: 1, list: 2]

    assert public_functions(ArquivixNotas.Resources.Devices) == [delete: 2, register: 3]

    assert public_functions(ArquivixNotas.Resources.NotificationPreferences) ==
             [get: 1, update: 2]

    assert public_functions(ArquivixNotas.Resources.Certificates) ==
             [list: 2, list: 3, procurador: 2, remove: 3, upload: 4, upload: 5]

    assert public_functions(ArquivixNotas.Resources.Invoices) ==
             [
               calculate: 2,
               cancel: 3,
               cancel: 4,
               correct: 3,
               create: 2,
               create: 3,
               create_batch: 2,
               create_inutilization: 2,
               create_inutilization: 3,
               discard: 2,
               download_url: 3,
               event_xml: 3,
               events: 2,
               events: 3,
               get: 2,
               get_by_external_id: 2,
               inutilization_xml: 3,
               iterate: 1,
               iterate: 2,
               list: 1,
               list: 2,
               list_inutilizations: 2,
               list_inutilizations: 3,
               mark_paid: 2,
               number_gaps: 2,
               number_gaps: 3,
               numbering: 2,
               numbering: 3,
               overview: 1,
               overview: 2,
               pdf: 2,
               pdf: 3,
               pix: 2,
               resubmit: 3,
               review: 3,
               send_email: 2,
               send_email: 3,
               set_payment_terms: 4,
               substitute: 3,
               substitute: 4,
               sync: 2,
               unmark_paid: 2,
               validate: 2,
               validate: 3,
               xml: 2
             ]

    assert public_functions(ArquivixNotas.Resources.Webhooks) ==
             [create: 2, list: 1, list: 2, remove: 2, test: 2]

    assert public_functions(ArquivixNotas.Resources.Webhooks.Deliveries) ==
             [iterate: 1, iterate: 2, list: 1, list: 2, retry: 2, stats: 1, stats: 2]

    assert public_functions(ArquivixNotas.Resources.Credits) ==
             [
               balance: 1,
               history: 1,
               history: 2,
               iterate_history: 1,
               iterate_history: 2,
               plans: 1,
               plans: 2,
               preview_purchase: 2
             ]

    assert public_functions(ArquivixNotas.Resources.Billing) == [plan: 1, usage: 1]

    assert public_functions(ArquivixNotas.Resources.Plans) == [
             get: 2,
             get: 3,
             list: 1,
             list: 2,
             quote: 2
           ]

    assert public_functions(ArquivixNotas.Resources.Health) == [live: 1, ready: 1]
  end

  defp public_functions(module) do
    Code.ensure_loaded!(module)
    module.__info__(:functions) |> Enum.sort()
  end
end
