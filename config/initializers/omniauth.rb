# Keycloak / OIDC SSO — gated on KEYCLOAK_ENABLED so the app falls back to
# password-only auth when the env flag is unset (CI, local dev, etc).
return unless ENV["KEYCLOAK_ENABLED"].to_s.match?(/\A(1|true|yes|on)\z/i)

require "omniauth"
require "omniauth_openid_connect"
require "net/http"
require "json"

OmniAuth.config.allowed_request_methods         = %i[post]
OmniAuth.config.silence_get_warning             = true
OmniAuth.config.logger                          = Rails.logger
OmniAuth.config.failure_raise_out_environments  = []

# We disable discovery — the underlying `openid_connect` gem hardcodes https
# for the well-known URL — and supply Keycloak's standard endpoints directly.
# KEYCLOAK_INTERNAL_URL overrides the server-side base when the issuer
# hostname isn't reachable from inside the compose network.
issuer_url        = ENV.fetch("KEYCLOAK_ISSUER")
issuer_uri        = URI.parse(issuer_url)
realm_path        = issuer_uri.path.chomp("/")
internal_override = ENV["KEYCLOAK_INTERNAL_URL"].to_s
internal_base     = internal_override.empty? ? "#{issuer_uri.scheme}://#{issuer_uri.host}:#{issuer_uri.port}" : internal_override.chomp("/")

# With discovery off, the strategy needs the JWK Set explicitly — otherwise
# JSON::JWT.decode(id_token, nil) crashes with `undefined method 'include?' for nil`.
# Fetch JWKS once at boot with retry; pass the full set as JSON, the strategy
# parses it into JSON::JWK::Set and selects by `kid` at verification time.
def self.fetch_keycloak_jwks(jwks_url, attempts: 30, delay: 2)
  uri = URI.parse(jwks_url)
  attempts.times do |i|
    begin
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 5) do |http|
        http.request(Net::HTTP::Get.new(uri.request_uri))
      end
      if response.code.to_i.between?(200, 299)
        Rails.logger.info("[SSO] JWKS loaded from #{jwks_url} on attempt #{i + 1}")
        return response.body
      end
      Rails.logger.warn("[SSO] JWKS fetch attempt #{i + 1}/#{attempts}: HTTP #{response.code}")
    rescue StandardError => e
      Rails.logger.warn("[SSO] JWKS fetch attempt #{i + 1}/#{attempts}: #{e.class}: #{e.message}")
    end
    sleep delay
  end
  Rails.logger.error("[SSO] JWKS unavailable after #{attempts} attempts; OIDC sign-in will fail.")
  nil
end

jwks_url      = "#{internal_base}#{realm_path}/protocol/openid-connect/certs"
keycloak_jwks = fetch_keycloak_jwks(jwks_url)

# CSRF protection comes from `omniauth-rails_csrf_protection` — its railtie
# sets OmniAuth.config.request_validation_phase to a Rails-aware token
# verifier. No middleware insertion, so it's anchor-free.
Rails.application.config.middleware.use OmniAuth::Builder do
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

Rails.application.config.to_prepare do
  Rails.application.routes.append do
    get  "/sso",                    to: "omniauth_callbacks#login",    as: :sso_login
    get  "/auth/keycloak/callback", to: "omniauth_callbacks#keycloak"
    post "/auth/keycloak/callback", to: "omniauth_callbacks#keycloak"
    get  "/auth/failure",           to: "omniauth_callbacks#failure"
  end
end
