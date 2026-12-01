module Mutations
  class DenyTimeOff < BaseMutation
    description "Deny a pending time-off request"

    argument :id, ID, required: true

    def resolve(id:)
      request = TimeOffRequest.find(id)
      request.deny!
      success(request)
    rescue TimeOffRequest::InvalidTransition => e
      failure(e.message, request)
    end
  end
end
