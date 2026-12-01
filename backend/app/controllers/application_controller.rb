class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound do |error|
    render json: { errors: ["#{error.model || 'Record'} not found"] }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { errors: error.record.errors.full_messages }, status: 422
  end

  rescue_from ActionController::ParameterMissing do |error|
    render json: { errors: [error.message] }, status: :bad_request
  end
end
