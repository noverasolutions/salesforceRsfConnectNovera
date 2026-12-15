# Security

## What this package does

- Talks only to the Salesforce My Domain you configure (`/services/oauth2/authorize` and `/services/oauth2/token`). No telemetry, no other hosts.
- Browser login uses OAuth 2.0 authorization code with PKCE (S256) and a random `state` value, via httr2.
- Contains no credentials. Each org uses its own External Client App: Novera never sees your key, secret or tokens.

## What you are responsible for

- **Token file.** The refresh token is saved unencrypted in the Windows user's R data folder (`tools::R_user_dir("salesforceRsfConnectNovera", "data")`). Anyone who can read that profile can use it until it is revoked. Run batches under a dedicated integration user with least-privilege permissions.
- **`.Renviron`.** Holds the consumer key and secret in plain text. Restrict access to the user profile. With PKCE, the secret is optional if the app does not require it.
- **Revocation.** Tokens can be revoked at any time in Salesforce (Setup > Connected Apps OAuth Usage, or on the user record).

## Installing safely

Pin a released version instead of the latest commit:

```r
remotes::install_github("noverasolutions/salesforceRsfConnectNovera@v0.1.0")
```

The code is about 90 lines in `R/sf_connect.R`: review it before installing.

## Reporting a vulnerability

Email info@novera.io. Please do not open a public issue for security problems.
