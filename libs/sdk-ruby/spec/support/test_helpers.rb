# frozen_string_literal: true

require 'json'

module TestHelpers
  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def sandbox_response(data = {}) = JSON.dump(sandbox_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def sandbox_response_data(data = {})
    { id: '0xff', organizationId: '1', user: 'daytona', env: {}, labels: {}, public: false,
      networkBlockAll: false, target: 'dev', cpu: 1.0, gpu: 1.0, memory: 1.0, disk: 1.0 }.merge(data)
  end
end
