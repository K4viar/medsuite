# VIDaaS qualified signing integration

Status: provider adapter and detached CMS verification implemented; production signing is not enabled.

The free CFM cloud certificate is issued to eligible physicians. It does not automatically grant a third-party application an IntegraICP channel. See the [CFM FAQ](https://certificadodigital.cfm.org.br/perguntas-frequentes/), [Valid Health onboarding](https://validcertificadora.com.br/pages/vidaas-health) and [IntegraICP v3 API](https://developers.integraicp.com.br/api-reference/v3/index.html).

The server-side `VidaasSigningAttempt` in vault-crypto implements a single-use five-minute authorization attempt, PKCE, explicit Valid VIDaaS selection, immutable content and SHA-256-only document submission, fixed HTTPS provider origin, bounded responses, and CMS verification against supplied trusted roots and the certificate obtained from the credential. It requires revocation evidence by default and never accepts only a successful provider status. Synthetic certificates and mock provider responses test cryptography and failure handling without real patient records. This is not a complete ITI policy, identity, PAdES, or long-term validation implementation.

## Production gate

- Obtain a channel enabled for VIDaaS and register an exact HTTPS callback with Valid. Confirm commercial terms, provider naming, callback payload and revocation support in the live sandbox.
- Bind the provider CPF to a verified local professional account; do not accept a freely supplied CPF as proof of physician identity or CRM registration.
- Freeze the exact PDF bytes/revision, prepare the PDF ByteRange and CMS embedding according to the applicable ICP-Brasil PAdES policy, and require explicit authorization through the physician's VIDaaS app. Only the digest and provider-required clinician identification leave Pluma Health.
- Associate callback with the current authenticated session, local clinician and pending revision. Reject expired/replayed callbacks and stale document revisions. Keep tokens in memory, never in logs, backups, or browser storage.
- Verify certificate identity, chain, appropriate policy, fresh revocation information and applicable timestamp requirements against independently configured ICP-Brasil trust anchors. Validate final PDFs independently with ITI. Preserve exact signed PDF bytes and verification evidence in the durable clinical archive; amendments are new signed versions.
- Until these checks are complete, internal clinical approval and symbolic signatures remain distinct from qualified signatures. The print screen offers a manual link to the official portal; there is no automatic transmission to that portal and no claim that manually attached PDFs have been independently validated.

The provider endpoint itself is not a timestamp authority. Existing RFC 3161 timestamp support remains separate.
