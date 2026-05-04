require "rails/engine"

# The gem's Railtie sets OmniAuth.config.request_validation_phase to a
# Rails-aware token verifier (matches what `form_authenticity_token`
# produces). Bundler doesn't auto-require transitive deps of a path-gem,
# so the Railtie never registers unless we explicitly load it here.
# Without this, OmniAuth falls back to its default Rack::Protection-based
# verifier, which rejects valid Rails CSRF tokens.
require "omniauth/rails_csrf_protection"

module Base14
  class Engine < ::Rails::Engine
    isolate_namespace Base14

    # Wire OmniAuth + Keycloak OIDC at host boot.
    # Gated on KEYCLOAK_ENABLED so the engine is a no-op when SSO isn't
    # configured (CI builds, password-only deployments, etc).
    initializer "base14.omniauth", before: :build_middleware_stack do |app|
      next unless ENV["KEYCLOAK_ENABLED"].to_s.match?(/\A(1|true|yes|on)\z/i)

      require "omniauth"
      require "omniauth_openid_connect"
      require "net/http"
      require "json"

      OmniAuth.config.allowed_request_methods         = %i[post]
      OmniAuth.config.silence_get_warning             = true
      OmniAuth.config.logger                          = Rails.logger
      OmniAuth.config.failure_raise_out_environments  = []

      issuer_url        = ENV.fetch("KEYCLOAK_ISSUER")
      issuer_uri        = URI.parse(issuer_url)
      realm_path        = issuer_uri.path.chomp("/")
      internal_override = ENV["KEYCLOAK_INTERNAL_URL"].to_s
      internal_base     = internal_override.empty? ? "#{issuer_uri.scheme}://#{issuer_uri.host}:#{issuer_uri.port}" : internal_override.chomp("/")

      jwks_url = "#{internal_base}#{realm_path}/protocol/openid-connect/certs"
      keycloak_jwks = Base14::JwksFetcher.fetch(jwks_url)

      app.middleware.use OmniAuth::Builder do
        provider :openid_connect, {
          name:                   :keycloak,
          issuer:                 issuer_url,
          discovery:              false,
          scope:                  %i[openid email profile],
          response_type:          :code,
          pkce:                   true,
          client_auth_method:     :basic,
          client_signing_alg:     :RS256,
          client_jwk_signing_key: keycloak_jwks,
          client_options: {
            identifier:             ENV.fetch("KEYCLOAK_CLIENT_ID"),
            secret:                 ENV.fetch("KEYCLOAK_CLIENT_SECRET"),
            redirect_uri:           ENV.fetch("KEYCLOAK_REDIRECT_URI"),
            scheme:                 issuer_uri.scheme,
            host:                   issuer_uri.host,
            port:                   issuer_uri.port,
            authorization_endpoint: "#{issuer_url}/protocol/openid-connect/auth",
            end_session_endpoint:   "#{issuer_url}/protocol/openid-connect/logout",
            token_endpoint:         "#{internal_base}#{realm_path}/protocol/openid-connect/token",
            userinfo_endpoint:      "#{internal_base}#{realm_path}/protocol/openid-connect/userinfo",
            jwks_uri:               jwks_url
          }
        }
      end
    end
  end
end
