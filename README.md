# salesforceRsfConnectNovera

OAuth login for [salesforcer](https://github.com/StevenMMortimer/salesforcer) that works with orgs requiring PKCE.

salesforcer's `sf_auth(username, password, security_token)` uses the SOAP `login()` call, which Salesforce retires in Summer '27 and already blocks by default in new orgs. Its OAuth option can't send PKCE, which new External Client Apps require. `sf_connect()` logs in with httr2 (PKCE included) and hands the token to salesforcer. Everything else in salesforcer stays the same.

## Install

```r
install.packages(c("salesforcer", "httr2", "httpuv", "remotes"))
remotes::install_github("noverasolutions/salesforceRsfConnectNovera@v0.1.0")
```

The repo is public, so no GitHub token is needed.

## Salesforce setup (once per org)

Create an External Client App:

- Enable OAuth, callback URL `http://localhost:1410/`
- Scopes: `api`, `refresh_token`
- Note the consumer key and secret

## R setup (once per machine)

Add to `~/.Renviron` (run `file.edit("~/.Renviron")`), then restart R:

```
SF_DOMAIN=https://yourdomain.my.salesforce.com
SF_CLIENT_ID=your_consumer_key
SF_CLIENT_SECRET=your_consumer_secret
```

Log in once, in RStudio:

```r
salesforceRsfConnectNovera::sf_connect(login = TRUE)
```

A browser opens. Approve access.

## Use

```r
library(salesforcer)
salesforceRsfConnectNovera::sf_connect()
sf_user_info()$userFullName
```

No browser after the first login: the refresh token is saved and renewed on every run. See `inst/examples/batch.R` for a scheduled job.

## Good to know

- The token is stored per org in `tools::R_user_dir("salesforceRsfConnectNovera", "data")`, outside any project. Set `SF_TOKEN_FILE` to use another path. A scheduled batch must run as the same Windows user that did the first login. Treat the file like a password.
- If the org expires refresh tokens after a period without use (often 30 days), a batch that stops running for longer than that needs a new `sf_connect(login = TRUE)`.
- The access token lasts for the org's session timeout. For a very long job, call `sf_connect()` again midway.
- Never commit `.Renviron` or `.rds` files. The `.gitignore` already excludes them.
