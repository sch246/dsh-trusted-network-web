# Generated pairing record invalidated the alpha.2 patch receipt

Record ID: `SRC-2026-09-02-GENERATED-PAIRING-RECEIPT-DRIFT`

Status: confirmed installation ownership failure during formal alpha.2 recomposition.

## Observed event

On 2026-09-02, the alpha.2 setup applied `patches/deepseek-harness.patch`, wrote its ownership receipt, regenerated `docs/config-catalog.md`, and then refreshed `docs/config-catalog.i18n.yaml` with the translation-pairing writer. After setup completed, the recorded patch could not pass an exact reverse check because its static hunk for `docs/config-catalog.i18n.yaml` described the pre-generation digest pair. Excluding only that generated pairing record made the complete remaining patch reverse cleanly.

## Decision

The generated translation-pairing record is derived installation output, not a statically owned Host patch region. The alpha.2 patch omits that file; setup and uninstall continue to regenerate it after changing the owned Host source and generated catalog.

This record establishes receipt and patch behavior only. It does not establish browser or network acceptance.
