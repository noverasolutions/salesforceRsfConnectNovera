#' Connect salesforcer to Salesforce with OAuth (PKCE)
#'
#' Logs in with the OAuth 2.0 authorization code flow plus PKCE (via httr2),
#' then hands the access token to salesforcer. Every salesforcer function
#' (sf_query, Bulk 2.0, SOAP calls, Metadata...) then works as usual.
#'
#' The first time, run it in RStudio with `login = TRUE`: a browser opens and
#' you approve access. The refresh token is saved to `token_file`. After that,
#' `sf_connect()` refreshes silently, so it works in scheduled batches.
#'
#' @param login `TRUE` forces the browser login. Only works in an
#'   interactive session.
#' @param domain My Domain URL, e.g. "https://acme.my.salesforce.com".
#'   Defaults to the `SF_DOMAIN` environment variable.
#' @param client_id,client_secret Consumer key and secret of the External
#'   Client App. Default to `SF_CLIENT_ID` and `SF_CLIENT_SECRET`.
#' @param token_file Where the token is stored. Defaults to `SF_TOKEN_FILE`,
#'   or a per-org file in the user's R data folder.
#' @param redirect_uri Must match the app's callback URL exactly.
#' @return Invisibly, the salesforcer state (auth method, instance URL).
#' @export
sf_connect <- function(login = FALSE,
                       domain = Sys.getenv("SF_DOMAIN"),
                       client_id = Sys.getenv("SF_CLIENT_ID"),
                       client_secret = Sys.getenv("SF_CLIENT_SECRET"),
                       token_file = sf_token_path(domain),
                       redirect_uri = "http://localhost:1410/") {

  if (!nzchar(domain))    stop("No Salesforce domain. Set SF_DOMAIN in ~/.Renviron or pass `domain`.", call. = FALSE)
  if (!nzchar(client_id)) stop("No client id. Set SF_CLIENT_ID in ~/.Renviron or pass `client_id`.", call. = FALSE)
  domain <- sub("/+$", "", domain)

  client <- httr2::oauth_client(
    id        = client_id,
    secret    = if (nzchar(client_secret)) client_secret else NULL,
    token_url = paste0(domain, "/services/oauth2/token"),
    name      = "salesforceRsfConnectNovera"
  )

  if (login || !file.exists(token_file)) {
    if (!interactive()) {
      stop("No saved Salesforce token at ", token_file,
           ". Run salesforceRsfConnectNovera::sf_connect(login = TRUE) once in RStudio.", call. = FALSE)
    }
    tok <- httr2::oauth_flow_auth_code(
      client,
      auth_url     = paste0(domain, "/services/oauth2/authorize"),
      redirect_uri = redirect_uri
    )
  } else {
    old <- readRDS(token_file)
    if (is.null(old$refresh_token)) {
      stop("Saved token has no refresh token. Run sf_connect(login = TRUE).", call. = FALSE)
    }
    # Salesforce may rotate refresh tokens: httr2 warns when it changes,
    # and we save the new one below, so the warning is expected.
    tok <- suppressWarnings(
      httr2::oauth_flow_refresh(client, refresh_token = old$refresh_token)
    )
    if (is.null(tok$refresh_token)) tok$refresh_token <- old$refresh_token
  }

  dir.create(dirname(token_file), recursive = TRUE, showWarnings = FALSE)
  saveRDS(tok, token_file)

  # Hand the access token to salesforcer. salesforcer sends a session id as
  # a Bearer token (REST, Bulk 2.0), X-SFDC-Session (Bulk 1.0) and in the
  # SOAP SessionHeader, and an OAuth access token is valid in all three.
  st <- salesforcer::salesforcer_state()
  st$auth_method  <- "Basic"
  st$token        <- NULL
  st$session_id   <- tok$access_token
  st$instance_url <- if (!is.null(tok$instance_url)) tok$instance_url else domain

  invisible(list(auth_method = st$auth_method, instance_url = st$instance_url))
}

#' Default token file location
#'
#' One file per org, in the user's R data folder (outside any project, so it
#' never ends up in Git).
#'
#' @param domain My Domain URL.
#' @export
sf_token_path <- function(domain = Sys.getenv("SF_DOMAIN")) {
  custom <- Sys.getenv("SF_TOKEN_FILE")
  if (nzchar(custom)) return(custom)
  host <- sub("^https?://", "", sub("/+$", "", domain))
  file.path(tools::R_user_dir("salesforceRsfConnectNovera", "data"),
            paste0(gsub("[^A-Za-z0-9.-]", "_", host), ".rds"))
}
