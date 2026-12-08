# Fabric Apps with Rayfin

**Atlanta, USA** | Code-first application platform for Microsoft Fabric

Rayfin is the developer SDK and CLI behind Microsoft Fabric Apps. It uses TypeScript data models and decorators to create database schemas and GraphQL APIs, while Fabric provides authentication, hosting, storage, functions, item permissions, and managed backend services.

![Fabric Apps with Rayfin architecture](assets/images/fabric-rayfin-architecture.png)

## What Rayfin provides

| Capability | How it works |
| --- | --- |
| **Data models to APIs** | Decorate TypeScript classes with `@entity()`, `@role()`, `@text()`, `@uuid()`, and related types. Rayfin applies the schema and generates GraphQL endpoints. |
| **Row-level security** | Add `@role` policies to entities. Data access follows the caller's Rayfin token and the configured data policies. |
| **Functions** | Run TypeScript server-side for secrets, privileged data, external APIs, or app workflows that must not execute in the browser. |
| **Storage** | Define typed folders and authenticated access rules over Fabric/OneLake-backed storage. |
| **Connectors** | Read or write supported lakehouse, warehouse, SQL, or semantic-model sources. Some operations require application identity; semantic models are delegated-only in current Rayfin CLI guidance. |
| **Authentication** | Fabric SSO with Microsoft Entra ID is supported after deployment. Email/password auth is for local development only. |
| **Static hosting** | Build the frontend and upload it as static content with protected or anonymous asset access according to the app configuration. |

Fabric Apps does not remove the need for workspace and item permissions. A user still needs the app item permission and the source permissions required by connectors or functions.

## Prerequisites

- Microsoft Fabric access.
- A Fabric workspace where you have Contributor, Member, or Admin permission.
- A workspace with an active Fabric trial/capacity such as F16 or another workload-sized SKU, or a Power BI Pro experience workspace where allowed.
- Node.js and npm.
- Tenant administration that enables the **Fabric Apps** workload when required.

The tenant administrator enables the workload in the Fabric admin portal:

1. Open **Tenant settings**.
2. Find **Fabric Apps**.
3. Enable it for the organization or a security group.
4. Apply and allow tenant-setting propagation.

Licensing and regional availability can change; confirm the current Fabric Apps limits and Fabric region availability before a live deployment.

## Create a project

Create a project from the Microsoft Fabric template:

```powershell
npm create @microsoft/rayfin@latest my-app --workspace <workspace-name>
cd my-app
```

For an existing or empty project:

```powershell
npx rayfin init .
```

A universal app project generally contains:

```text
rayfin/rayfin.yml
packages/frontend/
packages/data/
packages/shared/
rayfin/.env
rayfin/.deployments.json
```

The default scaffold disables data until explicitly enabled:

```powershell
npm run pack:add -- data-modeling
```

## Define data models and RLS

Example entity shape:

```typescript
import {
  entity,
  role,
  text,
  uuid,
  boolean,
  date,
} from '@microsoft/rayfin-core';

@entity()
@role('authenticated', '*', {
  policy: (claims, item) => claims.sub.eq(item.user_id),
})
export class Todo {
  @uuid() id!: string;
  @text({ min: 1, max: 100 }) title!: string;
  @boolean() isCompleted!: boolean;
  @date() createdAt!: Date;
  @text({ optional: true }) dueDate?: Date;
  @text({ max: 255 }) user_id!: string;
}
```

The `@role` policy is enforced in the Rayfin data layer, but it does not replace Fabric workspace/item permissions or source permissions. Test permitted and denied identities, and use delegated mode for semantic models and other sources that require caller context.

## Connect Fabric data

Add and inspect a connector:

```powershell
npx rayfin connector types
npx rayfin connector search --all-workspaces
npx rayfin connector add --type fabric-warehouse --name MoveWarehouse
npx rayfin connector list
npx rayfin connector inspect --name MoveWarehouse
```

Rayfin can connect to supported lakehouse SQL endpoints, warehouses, SQL databases, and semantic models. The deployment may use application or delegated authentication. Application mode requires source permissions for the app identity; delegated mode preserves caller/source access and requires each caller to have source permissions.

Use `npx rayfin connector invoke` to test an operation deliberately. Do not assume discovery, item access, RLS, or source access grants one another.

## Add server-side Functions

Initialize Functions:

```powershell
npx rayfin functions init
```

Use Functions for secrets, privileged operations, external APIs, model calls, or data workflows that must not run in the browser. Keep credentials and resource tokens on the server.

Functions with application authentication use the app item's identity for external resources. The app item owner may be the relevant app identity. Grant the app identity only the required external permissions. Caller-preserving data access should use `ctx.getDataClient()` and the caller's Rayfin token/data policies.

## Run locally

```powershell
npx rayfin dev
```

Run the local frontend and connected development services. Fabric-backed Storage has no local emulator, and full deployment/tenant settings still matter for production behavior.

## Deploy to Fabric

Sign in and preview deployment:

```powershell
npx rayfin login
npx rayfin up --dry-run --verbose
```

Deploy:

```powershell
npx rayfin up
```

Rayfin deployment:

1. Creates or reuses a Fabric Apps item.
2. Retrieves a publishable key.
3. Syncs `rayfin/rayfin.yml` services and auth settings.
4. Applies the generated database schema.
5. Applies storage folder declarations and permissions.
6. Builds and uploads static frontend content.
7. Saves deployment IDs and URLs for repeat updates.

After deployment, only Fabric brokered Entra SSO is supported for the deployed app.

## Update and verify

```powershell
npx rayfin up db apply
npx rayfin up storage apply
npx rayfin up staticapp deploy
npx rayfin up status
npx rayfin up status --json
```

Destructive schema or storage operations can require explicit force confirmation. A forced data operation can cause data loss, so review and accept the listed impact before proceeding.

## Agent and AI application use

Rayfin is useful for a Copilot Studio or Foundry application boundary:

- Rayfin exposes typed APIs and server Functions.
- Foundry or Copilot Studio calls the approved API/tool endpoint.
- RLS and source permissions determine effective data access.
- Managed identity and application identity apply to external Azure or GitHub resources only after explicit RBAC.
- The UI can enforce human review before consequential actions.
- APIM can be placed in front of external APIs when routing, quotas, caching, policy, or MCP governance is required.
- Foundry per-request diagnostics can provide model/deployment/token/caller context where supported.

Rayfin should not be presented as the same capability as Fabric IQ or Microsoft Foundry Managed Compute. It is an app-building and backend/hosting platform.

## Public Microsoft references

- [What is Fabric Apps?](https://learn.microsoft.com/en-us/fabric/apps/overview)
- [Create and deploy your first Fabric app with the Rayfin CLI](https://learn.microsoft.com/en-us/fabric/apps/create-app-with-cli)
- [Deploy a Fabric app to Fabric](https://learn.microsoft.com/en-us/fabric/apps/deploy-app)
- [Rayfin CLI reference](https://learn.microsoft.com/en-us/fabric/apps/cli-reference)
- [Fabric region availability](https://learn.microsoft.com/en-us/fabric/admin/region-availability)
