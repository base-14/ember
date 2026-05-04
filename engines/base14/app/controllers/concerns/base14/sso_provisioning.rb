module Base14
  module SsoProvisioning
    extend ActiveSupport::Concern

    private
      def find_or_create_user_from_omniauth(auth)
        email = auth.dig("info", "email").to_s.downcase.strip
        return nil if email.blank?

        ::User.find_by(email_address: email) || provision_user(email, auth)
      end

      def provision_user(email, auth)
        return nil unless ENV["SSO_AUTO_PROVISION"].to_s.match?(/\A(1|true|yes|on)\z/i)

        ::User.create!(
          email_address: email,
          name:          auth.dig("info", "name").presence || email.split("@").first,
          password:      SecureRandom.hex(32)
        )
      end
  end
end
