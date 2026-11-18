terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.25.0"
    }
  }
  backend "gcs" {
    bucket = "hyphenspace"
    prefix = "aws/cognito"
  }
}

provider "aws" {
  # Configuration options
}

resource "aws_cognito_user_pool" "user_pool" {
  name                     = "pool"
  auto_verified_attributes = ["email"]

  mfa_configuration = "OPTIONAL"
  software_token_mfa_configuration {
    enabled = true
  }

  admin_create_user_config {
    allow_admin_create_user_only = true
  }
}

variable "application_map" {
  type = map(string)
  default = {
    "Actual"    = "https://actual.hyphenspace.net/openid/callback",
    "FreshRSS"  = "https://freshrss.hyphenspace.net/i/oidc/",
    "Gitea"     = "https://gitea.hyphenspace.net/user/oauth2/cognito/callback",
    "Grafana"   = "https://grafana.hyphenspace.net/",
    "Komga"     = "https://komga.hyphenspace.net/login/oauth2/code/cognito"
    "linkding"  = "https://linkding.hyphenspace.net/oidc/callback/"
    "PVE1"      = "https://pve1.hyphenspace.net",
    "Step CA"   = "http://localhost:10000",
    "Tailscale" = "https://login.tailscale.com/a/oauth_response"
    "Papra"     = "https://papra.hyphenspace.net/api/auth/oauth2/callback/cognito",
    "Jellyfin"  = "https://jellyfin.hyphenspace.net/sso/OID/redirect/cognito",
  }
}

variable "application_map_no_secret" {
  type = map(string)
  default = {
    "incus" = "https://incus.hyphenspace.net/oidc/callback",
  }
}

resource "aws_cognito_user_pool_client" "userpool_client" {
  depends_on = [
    aws_cognito_identity_provider.aws_iam_identity_center
  ]
  for_each = var.application_map

  name                                 = each.key
  user_pool_id                         = aws_cognito_user_pool.user_pool.id
  callback_urls                        = [each.value]
  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["email", "openid", "profile"]
  supported_identity_providers         = ["AWS-SSO"]
  generate_secret                      = true
  refresh_token_rotation {
    feature                    = "ENABLED"
    retry_grace_period_seconds = 0
  }
}

resource "aws_cognito_user_pool_client" "userpool_client2" {
  for_each = var.application_map_no_secret

  name                                 = each.key
  user_pool_id                         = aws_cognito_user_pool.user_pool.id
  callback_urls                        = [each.value]
  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["email", "openid", "profile"]
  supported_identity_providers         = [aws_cognito_identity_provider.aws_iam_identity_center.provider_name]
  generate_secret                      = false
}


resource "aws_cognito_user_pool_domain" "main" {
  domain                = "tantalum"
  user_pool_id          = aws_cognito_user_pool.user_pool.id
  managed_login_version = 1
}

resource "aws_cognito_identity_provider" "aws_iam_identity_center" {
  lifecycle {
    ignore_changes = [
      provider_details["ActiveEncryptionCertificate"],
      provider_details["SSORedirectBindingURI"],
      provider_details["SLORedirectBindingURI"]
    ]
  }

  user_pool_id  = aws_cognito_user_pool.user_pool.id
  provider_name = "AWS-SSO"
  provider_type = "SAML"

  provider_details = {
    MetadataURL = "https://portal.sso.us-east-1.amazonaws.com/saml/metadata/MDA4OTcxNjU0NDc4X2lucy03MjIzYjRiMDM5ZTYxOGIz"
  }

  attribute_mapping = {
    email              = "email"
    given_name         = "firstName"
    family_name        = "lastName"
    name               = "name"
    preferred_username = "preferred_username"
  }
}
