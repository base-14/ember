module Base14
  # SSO entry points and OmniAuth callback handler. Inherits from the host's
  # ApplicationController so we can call the host's `start_new_session_for`
  # and `post_authenticating_url` helpers and reuse the existing session
  # machinery — no parallel auth path.
  class SsoController < ::ApplicationController
    include Base14::SsoProvisioning

    allow_unauthenticated_access only: %i[ login keycloak failure ]

    rescue_from StandardError do |error|
      Rails.logger.error("[base14/sso] #{error.class}: #{error.message}\n#{error.backtrace&.first(5)&.join("\n")}")
      redirect_to main_app.new_session_url, alert: "Sign-in failed."
    end

    def login
      render layout: false, html: <<~HTML.html_safe
        <!doctype html><meta charset="utf-8"><title>Sign in</title>
        <form method="post" action="/auth/keycloak"
              style="font-family:system-ui;display:grid;place-items:center;min-height:100vh;margin:0">
          <input type="hidden" name="authenticity_token" value="#{form_authenticity_token}">
          <button style="padding:12px 24px;font-size:16px;cursor:pointer">
            Login
          </button>
        </form>
      HTML
    end

    def keycloak
      auth = request.env["omniauth.auth"]
      return redirect_to(main_app.new_session_url, alert: "SSO unavailable.") unless auth

      user = find_or_create_user_from_omniauth(auth)
      return redirect_to(main_app.new_session_url, alert: "Account not authorized.") unless user
      return redirect_to(main_app.new_session_url, alert: "Account inactive.") if user.respond_to?(:active?) && !user.active?

      start_new_session_for(user)
      redirect_to main_app.post_authenticating_url
    end

    def failure
      Rails.logger.warn("[base14/sso] failure: strategy=#{params[:strategy]} message=#{params[:message]}")
      redirect_to main_app.new_session_url, alert: "Sign-in cancelled or failed."
    end
  end
end
