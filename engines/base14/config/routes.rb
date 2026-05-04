Base14::Engine.routes.draw do
  get  "/sso",                    to: "sso#login",     as: :sso_login
  get  "/auth/keycloak/callback", to: "sso#keycloak"
  post "/auth/keycloak/callback", to: "sso#keycloak"
  get  "/auth/failure",           to: "sso#failure"
end
