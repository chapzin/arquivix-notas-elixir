defmodule ArquivixNotas.WebhooksTest do
  use ExUnit.Case, async: true

  alias ArquivixNotas.Webhooks

  @body ~s({"type":"nfse.invoice.authorized","data":{"id":"inv_1"}})
  @secret "whsec_test_123"
  @signature "sha256=8f9bd040d8f717b19618ab3395ddfa4b8c176b8dc863195227b88dd85426bbbc"

  describe "verify_signature/3" do
    test "accepts the known HMAC-SHA256 vector" do
      assert Webhooks.verify_signature(@body, @signature, @secret)
    end

    test "rejects a tampered body" do
      tampered = String.replace(@body, "inv_1", "inv_2")
      refute Webhooks.verify_signature(tampered, @signature, @secret)
    end

    test "rejects a wrong secret" do
      refute Webhooks.verify_signature(@body, @signature, "whsec_other")
    end

    test "rejects malformed headers" do
      raw = String.replace_prefix(@signature, "sha256=", "")

      refute Webhooks.verify_signature(@body, nil, @secret)
      refute Webhooks.verify_signature(@body, "", @secret)
      refute Webhooks.verify_signature(@body, raw, @secret)
      refute Webhooks.verify_signature(@body, "sha256=zzzz", @secret)
      refute Webhooks.verify_signature(@body, String.upcase(@signature), @secret)
    end

    test "rejects an empty secret or a non-binary body" do
      refute Webhooks.verify_signature(@body, @signature, "")
      refute Webhooks.verify_signature(nil, @signature, @secret)
    end

    test "accepts a header padded with whitespace" do
      assert Webhooks.verify_signature(@body, "  " <> @signature <> "  ", @secret)
    end
  end

  @v1_secret "whsec_test_123"
  @v1_timestamp "1797528000"
  @v1_body ~s({"id":"evt_1","type":"nfse.invoice.authorized"})
  @v1_signature "v1=426d10cefb4f5edfa3120727c67d6553affe160f8a5a86551f93e20c04b7f2a5"
  @v1_now 1_797_528_000

  defp verify_v1(overrides \\ []) do
    args =
      Keyword.merge(
        [
          body: @v1_body,
          timestamp: @v1_timestamp,
          signature: @v1_signature,
          secret: @v1_secret,
          now: @v1_now,
          tolerance: 300
        ],
        overrides
      )

    Webhooks.verify_signature_v1(args[:body], args[:timestamp], args[:signature], args[:secret],
      now: args[:now],
      tolerance: args[:tolerance]
    )
  end

  describe "verify_signature_v1/5" do
    test "accepts the known vector" do
      assert verify_v1()
      assert verify_v1(timestamp: " " <> @v1_timestamp, signature: @v1_signature <> "\n")
    end

    test "accepts up to 300 seconds in both directions and rejects beyond" do
      assert verify_v1(now: @v1_now + 300)
      assert verify_v1(now: @v1_now - 300)
      refute verify_v1(now: @v1_now + 360)
      refute verify_v1(now: @v1_now - 360)
      assert verify_v1(now: @v1_now + 360, tolerance: 600)
    end

    test "rejects a tampered body or a wrong secret" do
      refute verify_v1(body: String.replace(@v1_body, "evt_1", "evt_2"))
      refute verify_v1(secret: "whsec_other")
      refute verify_v1(secret: "")
    end

    test "rejects a missing or malformed timestamp" do
      for timestamp <- [nil, "", "abc", "1797528000.5", "1797528001"] do
        refute verify_v1(timestamp: timestamp), inspect(timestamp)
      end
    end

    test "rejects a missing or malformed v1 signature" do
      "v1=" <> hex = @v1_signature

      for signature <- [
            nil,
            "",
            hex,
            "sha256=" <> hex,
            "v1=" <> String.upcase(hex),
            String.slice(@v1_signature, 0..-3//1),
            "v1=zzzz"
          ] do
        refute verify_v1(signature: signature), inspect(signature)
      end
    end
  end
end
