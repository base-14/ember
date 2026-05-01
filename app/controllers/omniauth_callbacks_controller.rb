class OmniauthCallbacksController < ApplicationController
  include SsoProvisioning

  allow_unauthenticated_access only: %i[ login keycloak failure ]

  rescue_from StandardError do |error|
    Rails.logger.error("[SSO] #{error.class}: #{error.message}\n#{error.backtrace&.first(5)&.join("\n")}")
    redirect_to new_session_url, alert: "Sign-in failed."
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
    return redirect_to(new_session_url, alert: "SSO unavailable.") unless auth

    user = find_or_create_user_from_omniauth(auth)
    return redirect_to(new_session_url, alert: "Account not authorized.") unless user
    return redirect_to(new_session_url, alert: "Account inactive.") if user.respond_to?(:active?) && !user.active?

    start_new_session_for(user)
    redirect_to post_authenticating_url
  end

  def failure
    Rails.logger.warn("[SSO] failure: strategy=#{params[:strategy]} message=#{params[:message]}")
    redirect_to new_session_url, alert: "Sign-in cancelled or failed."
  end
end
