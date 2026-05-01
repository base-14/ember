.PHONY: build up down recreate logs setup-host

build:
	docker compose build campfire

up:
	docker compose up -d

down:
	docker compose down

recreate: build
	docker compose up -d --force-recreate --no-deps campfire

logs:
	docker compose logs -f --tail=200

# One-time: makes the browser resolve `keycloak.local` to localhost so the OIDC
# issuer URL works the same on the host and inside the compose network.
setup-host:
	@grep -qE '^[^#]*\bkeycloak\.local\b' /etc/hosts || \
	  (echo "Adding '127.0.0.1 keycloak.local' to /etc/hosts (sudo required)"; \
	   echo "127.0.0.1 keycloak.local" | sudo tee -a /etc/hosts >/dev/null)
	@grep -E '\bkeycloak\.local\b' /etc/hosts
