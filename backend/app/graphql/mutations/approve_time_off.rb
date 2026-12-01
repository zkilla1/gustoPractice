module Mutations
  class ApproveTimeOff < BaseMutation
    description "Approve a pending request and deduct the hours from the employee's PTO balance"

    argument :id, ID, required: true

    def resolve(id:)
      request = TimeOffRequest.find(id)
      request.approve!
      success(request)
    rescue TimeOffRequest::InvalidTransition => e
      failure(e.message, request)
    rescue ActiveRecord::RecordInvalid => e
      failure(e.record.errors.full_messages, request.reload)
    end
  end
end
