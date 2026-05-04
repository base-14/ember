require "net/http"
require "json"

module Base14
  # Fetches Keycloak's JWKS at engine boot with retry. Returned as a JSON
  # string so omniauth_openid_connect can parse it into a JSON::JWK::Set
  # via its `client_jwk_signing_key` option. We can't use OIDC discovery
  # because the underlying `openid_connect` gem hardcodes https for the
  # well-known URL, which breaks against http Keycloak.
  module JwksFetcher
    module_function

    def fetch(jwks_url, attempts: 30, delay: 2)
      uri = URI.parse(jwks_url)
      attempts.times do |i|
        begin
          response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 5) do |http|
            http.request(Net::HTTP::Get.new(uri.request_uri))
          end
          if response.code.to_i.between?(200, 299)
            Rails.logger.info("[base14/sso] JWKS loaded from #{jwks_url} on attempt #{i + 1}")
            return response.body
          end
          Rails.logger.warn("[base14/sso] JWKS fetch attempt #{i + 1}/#{attempts}: HTTP #{response.code}")
        rescue StandardError => e
          Rails.logger.warn("[base14/sso] JWKS fetch attempt #{i + 1}/#{attempts}: #{e.class}: #{e.message}")
        end
        sleep delay
      end
      Rails.logger.error("[base14/sso] JWKS unavailable after #{attempts} attempts; OIDC sign-in will fail until Keycloak is reachable at #{jwks_url}.")
      nil
    end
  end
end
