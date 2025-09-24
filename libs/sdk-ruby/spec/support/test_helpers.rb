# frozen_string_literal: true

require 'json'

module TestHelpers
  # @param data [Object]
  # @return [String]
  def to_json(data) = JSON.dump(data)

  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def sandbox_response(data = {}) = JSON.dump(sandbox_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def sandbox_response_data(data = {})
    { id: '0xff', organizationId: '1', user: 'daytona', env: {}, labels: {}, public: false,
      networkBlockAll: false, target: 'dev', cpu: 1.0, gpu: 1.0, memory: 1.0, disk: 1.0 }.merge(data)
  end

  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def port_preview_response(data = {}) = JSON.dump(port_preview_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def port_preview_response_data(data = {})
    { url: 'https://3000-sandbox-0xff.proxy.daytona.works', token: 'tkn_0xff' }.merge(data)
  end

  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def ssh_access_response(data = {}) = JSON.dump(ssh_access_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def ssh_access_response_data(data = {})
    { url: 'https://3000-sandbox-0xff.proxy.daytona.works', token: 'tkn_0xff' }.merge(data)
  end

  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def ssh_access_validation_response(data = {}) = JSON.dump(ssh_access_validation_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def ssh_access_validation_response_data(data = {})
    { valid: true, sandboxId: '0xff', runnerId: '0x33', runnerDomain: 'daytona.works' }.merge(data)
  end

  # @param data [Hash<Symbol, Object>]
  # @return [String]
  def volume_response(data = {}) = JSON.dump(volume_response_data(data))

  # @param data [Hash<Symbol, Object>]
  # @return [Hash<Symbol, Object>]
  def volume_response_data(_data = {})
    now = Time.now.to_s
    { id: '0x34', name: 'data', organizationId: '1', state: 'ready', createdAt: now, updatedAt: now, lastUsedAt: now,
      errorReason: nil }
  end
end
