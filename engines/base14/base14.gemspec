require_relative "lib/base14/version"

Gem::Specification.new do |spec|
  spec.name        = "base14"
  spec.version     = Base14::VERSION
  spec.authors     = ["base14"]
  spec.email       = ["dev@base14.local"]
  spec.summary     = "base14 customizations for Campfire: Keycloak SSO and tenant-aware authorization."
  spec.description = "Engine layered on basecamp/once-campfire that adds Keycloak OIDC sign-in and the room-realm authorization model used internally at base14."
  spec.license     = "MIT"

  spec.files = Dir["{app,config,lib}/**/*", "MIT-LICENSE", "README.md"]

  spec.required_ruby_version = ">= 3.2"

  spec.add_dependency "rails", ">= 8.0.0.alpha"

  spec.add_dependency "omniauth", "~> 2.1"
  spec.add_dependency "omniauth_openid_connect", "~> 0.8"
  spec.add_dependency "omniauth-rails_csrf_protection", "~> 1.0"
end
