# VIDaaS qualified signing integration

## Status and activation

The integrated desktop/web signing path is implemented, tested using synthetic A3 certificates and a mocked IntegraICP v3 provider, and **disabled unless locally commissioned**. Do not claim operational or regulatory readiness until a real physician signs a synthetic document and an independent ITI VALIDAR verification succeeds.

The free CFM cloud certificate is issued to eligible physicians; it does not automatically grant a third-party application an IntegraICP channel. See the [CFM FAQ](https://certificadodigital.cfm.org.br/perguntas-frequentes/), [Valid Health onboarding](https://validcertificadora.com.br/pages/vidaas-health), [IntegraICP v3 API](https://developers.integraicp.com.br/api-reference/v3/index.html), and [ITI roots](https://www.gov.br/iti/pt-br/assuntos/repositorio/repositorio-ac-raiz).

Obtain a channel enabled for VIDaaS and register an exact HTTPS callback with Valid. Confirm commercial terms, credential callback shape and RAW signature semantics with the provider. Use a dedicated minimal HTTPS callback that displays the returned credential identifier only; the physician copies it into the pending Pluma signing dialog. Avoid analytics, third-party scripts, URL logging, browser history retention and patient data on the callback. Do not expose the clinical vault or its HTTP service publicly to serve this callback. No callback hosting is deployed by this change.

On the local server, set PLUMA_VIDAAS_CONFIG to an absolute path to a private JSON file readable only by the operator/server account. The following is a template, not real credentials:

```json
{
  "channel": "YOUR_REGISTERED_CHANNEL",
  "callbackUri": "https://your-registered-callback.example/vidaas",
  "physicians": [
    {
      "vaultId": "YOUR_VAULT_ID",
      "userId": "VERIFIED_LOCAL_PHYSICIAN_ID",
      "cpf": "00000000000",
      "crm": "EXACT_VERIFIED_CRM_FROM_USER_PROFILE"
    }
  ],
  "roots": ["/absolute/path/official-icp-root.crt"],
  "intermediates": ["/absolute/path/issuing-ca.crt"],
  "crls": ["/absolute/path/issuing-ca.crl", "/absolute/path/root-ca.crl"]
}
```

The operator must verify CPF, active CRM and local account identity before creating a binding. The server only accepts an exact matching CRM, account and vault. The certificate itself must independently contain the bound CPF. Roots are pinned to ITI-published document-signing roots v4, v5, v6, v7, v12 and v13 as verified on 2026-12-05; TLS, code-signing, revoked and expired roots are not accepted. Reassess the official root and policy list on updates. The operator must maintain the issuing chain and fresh complete signed DER CRLs for every non-root certificate. Missing/stale/untrusted revocation evidence blocks signing. No automated CRL acquisition is included; use a controlled refresh process and atomic file replacement.

## Workflow and security boundaries

The physician selects a final static unsigned PDF, downloads the exact prepared bytes, compares every page with the approved clinical source, and explicitly attests the review. The PDF is not automatically rendered from the source, so the revision binding does not independently prove textual equivalence. Structured prescriptions, exam requests, certificates and approved encounter documents are supported. A different user cannot sign a revision on behalf of the approving physician. Each attempt is in memory, expires after five minutes and is bound to a session, vault, device, clinician, patient revision and source revision. Changes to either revision invalidate the operation.

The server uses PKCE and explicit Valid VIDaaS provider selection. Only the provider-required clinician identity and SHA-256 of DER signed attributes are sent to Valid, not the PDF, patient identity or clinical text. It creates an ICP-Brasil PAdES AD-RB 1.3 candidate (OID 2.16.76.1.7.1.11.1.3), with the official policy internal hash and signed attributes, and verifies the returned raw RSA signature, A3 identity, certificate path and fresh CRLs. The actual embedded PDF signature and full ByteRange are checked. Unsupported static PDF structures, invalid identities, revoked certificates, provider errors and expired/reused attempts fail closed.

The signed PDF and separate validation-evidence document (certificate chain, CRLs, hashes, policy and verification time) are written together in the vault transaction. The resulting clinical archive retains both original bytes and evidence; corrections are new signed revisions. Generic uploaded PDFs do not acquire verified metadata. Local verification time and AD-RB do not constitute a trusted embedded timestamp or PAdES LTV/AD-RA. The existing RFC3161 archive checkpoint evidence is separate.

## Release gates

- Provision the real channel and callback; validate the provider's credential authorization and RSA RAW responses.
- Verify a nonclinical signed PDF with [ITI VALIDAR](https://validar.iti.gov.br/) and an independent PDF viewer. Test revoked and expired certificates, clinician mismatch, replay and source changes.
- Confirm the operating procedure for CRL refresh, certificate rollover and account binding. Document consent/retention and applicable medical-document requirements.
- Test the signed-document workflow and backup recovery on the actual packaged platforms. Do not use real patient records for commissioning. Mobile signing UI is not yet implemented.
