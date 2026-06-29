module Admin
  module V1
    module Helpers
      module Authentication
        ADMIN_SWAGGER_DOC_PATH = "/api/admin/v1/swagger_doc".freeze
        private_constant :ADMIN_SWAGGER_DOC_PATH

        def encode_token(payload, expires_at)
          JWT.encode(payload.merge(exp: expires_at.to_i), jwt_secret, "HS256")
        end

        def skip_admin_user_authenticate?
          route&.settings&.[](:skip_admin_user_authenticate) ||
            request.path.start_with?(ADMIN_SWAGGER_DOC_PATH)
        end

        def authenticate!
          @current_payload = decode_token
          @current_admin_user = AdminUser.kept.active.find_by(id: current_payload["sub"])

          return if @current_admin_user

          error!({ error: "unauthorized", message: "Invalid token subject" }, 401)
        end

        def current_payload
          @current_payload
        end

        def current_admin_user
          @current_admin_user
        end

        private

        def decode_token
          token = bearer_token

          JWT.decode(token, jwt_secret, true, algorithm: "HS256").first
        rescue JWT::ExpiredSignature
          error!({ error: "unauthorized", message: "Token has expired" }, 401)
        rescue JWT::DecodeError
          error!({ error: "unauthorized", message: "Invalid token" }, 401)
        end

        def bearer_token
          scheme, token = headers["Authorization"].to_s.split(" ", 2)
          return token if scheme&.casecmp("Bearer")&.zero? && token.present?

          error!({ error: "unauthorized", message: "Missing bearer token" }, 401)
        end

        def jwt_secret
          Rails.application.secret_key_base
        end
      end
    end
  end
end
