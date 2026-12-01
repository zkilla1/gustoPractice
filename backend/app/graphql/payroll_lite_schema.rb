class PayrollLiteSchema < GraphQL::Schema
  query Types::QueryType
  mutation Types::MutationType

  # Guard against expensive, deeply nested queries.
  max_depth 10
  max_complexity 300

  rescue_from(ActiveRecord::RecordNotFound) do |error, _obj, _args, _ctx, _field|
    raise GraphQL::ExecutionError, "#{error.model || 'Record'} not found"
  end
end
