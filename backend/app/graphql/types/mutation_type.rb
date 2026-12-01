module Types
  class MutationType < Types::BaseObject
    field :request_time_off, mutation: Mutations::RequestTimeOff
    field :approve_time_off, mutation: Mutations::ApproveTimeOff
    field :deny_time_off, mutation: Mutations::DenyTimeOff
  end
end
