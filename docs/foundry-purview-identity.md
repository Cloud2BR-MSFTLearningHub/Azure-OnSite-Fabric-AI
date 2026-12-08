# Foundry and Purview: end-user tracking through APIM

When an application calls Foundry through Azure API Management (APIM), the gateway can use its **managed identity** to authenticate to the model. That identity represents APIM, not the person who submitted the request. If many people use the gateway, a backend audit record can therefore identify the same service principal for all of them.

```mermaid
flowchart LR
  U[Signed-in user] --> A[Application]
  A --> G[APIM validates user]
  G -->|Gateway managed identity| F[Foundry model]
  F --> P[Supported Purview integration]
```

The application and gateway must separately preserve **trusted user context**. Purview is not an inline hop that automatically knows the identity behind APIM; the exact integration, API, and policy determine what it receives and enforces.

## What each identity means

| Context | Source and purpose |
| --- | --- |
| End user | Entra user object ID and tenant ID from a validated user token; used for supported user attribution and policy context. |
| APIM managed identity | Gateway service principal used to obtain the backend token and authorized through least-privilege Azure roles. |
| Agent or tool identity | Identity used by an agent or tool for its own downstream access; it may differ from both the user and APIM. |
| Request/session ID | Operational correlation, not an authenticated user and not a substitute for supported user context. |

For example, Ana and Lee call the same APIM endpoint. Foundry authenticates both backend calls as the APIM managed identity. A properly validated and supported user-context mechanism can associate each call with Ana or Lee; a request ID alone cannot establish that association in Purview. A service-only job has no signed-in user and must not invent one.

## Design and configure the path

1. **Authenticate and authorize at the gateway.** Use Entra user tokens with the correct tenant and audience; enforce the API's delegated scopes or other route authorization. APIM's [validate-azure-ad-token policy](https://learn.microsoft.com/en-us/azure/api-management/validate-azure-ad-token-policy) validates the token; configure the accepted audience and claims. Do not treat an APIM subscription key alone as proof of a user.
2. **Derive identity from the validated token.** Use the validated `oid` and `tid` claims only after establishing that the token represents an interactive user. Reject missing or inappropriate user context for routes requiring a user. Never trust a client-supplied user ID, `X-Forwarded-For`, or identity header without a trusted proxy and explicit validation. Remove or overwrite any client-supplied identity metadata.
3. **Authenticate the backend separately.** Assign the APIM managed identity only the required model access and use [authentication-managed-identity](https://learn.microsoft.com/en-us/azure/api-management/authentication-managed-identity-policy). Limit policy-editing rights: editors can use the gateway's identity.
4. **Use a supported user-context mechanism.** For the applicable Azure OpenAI chat-completions API and SDK version, Microsoft's [end-user context guidance](https://learn.microsoft.com/en-us/azure/defender-for-cloud/gain-end-user-context-ai) describes `UserSecurityContext`, including end-user object ID, tenant ID, source IP, and application name. Derive these values at a trusted boundary, not from arbitrary request fields. For Defender alert enrichment, Microsoft recommends the user object ID and original source IP; collect IP only under an approved privacy policy. The Python SDK uses `extra_body`; follow the version-specific Microsoft sample rather than assuming this object works on every Foundry endpoint. Defender's documented enrichment does not support the Azure AI model inference API.
5. **Enable and scope Purview.** Follow [Purview for Foundry](https://learn.microsoft.com/en-us/purview/ai-azure-foundry) and the current [Foundry control-plane setup](https://learn.microsoft.com/en-us/azure/foundry/control-plane/how-to-manage-compliance-security). Check tenant permissions, licensing, pay-as-you-go billing, collection policies, retention, and data-processing approval. Microsoft's Defender onboarding guidance says its Purview integration does not currently include Foundry **agent data or context**; model-interaction coverage must not be presented as complete agent or MCP visibility.
6. **Correlate and verify.** Record an approved request ID and the distinct gateway and user context in authorized telemetry. Check the actual fields exposed in APIM, Foundry diagnostics, Purview Audit and Activity Explorer; join records only where a common identifier is actually present. Protect access to identity and interaction data and avoid logging access tokens or unnecessary prompt content.

Purview's documentation states that **Data Security Policies** for Foundry interactions require an Entra user-context token or an API call explicitly including user context. Other authentication scenarios can still produce audit and classified interaction records, but that is not equivalent to user-context policy enforcement. A pseudonymous telemetry key is useful for correlation but is not necessarily a supported Purview user-context value. For DLP enforcement, follow the applicable [Purview developer integration](https://learn.microsoft.com/en-us/purview/developer/secure-ai-with-purview); logging alone does not block a request.

## Validate before relying on it

| Test | Expected evidence |
| --- | --- |
| Two authorized users | Each request has the correct validated user context, while the backend authentication identity is APIM. Confirm actual Purview fields, not just application logs. |
| Invalid token, wrong audience, missing delegated scope, or app-only token on a user-only route | Request is rejected before the model call. |
| Forged user ID or forwarded IP | Client values are discarded or rejected; they cannot override trusted context. |
| Supported policy test | A tenant administrator verifies the intended Purview policy behavior with synthetic data; audit visibility alone is not proof of enforcement. |
| Fabric access | Allowed and denied users are tested against the actual data identity and RLS. User context in an AI request does not delegate Fabric access. |

The linked Azure OpenAI documentation warns that misspelled context fields can be silently ignored even when the API call succeeds. Verify the resulting records and supported schema for the exact API version. This is a design guide, not a claim that APIM or Purview is configured in this environment.

## References

- [Microsoft Purview for Microsoft Foundry](https://learn.microsoft.com/en-us/purview/ai-azure-foundry)
- [Gain end-user context for AI alerts](https://learn.microsoft.com/en-us/azure/defender-for-cloud/gain-end-user-context-ai)
- [Secure AI apps with Microsoft Purview](https://learn.microsoft.com/en-us/purview/developer/secure-ai-with-purview)
- [Defender for Cloud AI onboarding and Purview limitations](https://learn.microsoft.com/en-us/azure/defender-for-cloud/ai-onboarding)
- [APIM managed identities](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-use-managed-service-identity)
