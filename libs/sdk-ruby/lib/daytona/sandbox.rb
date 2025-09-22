# frozen_string_literal: true

module Daytona
  class Sandbox
    # @return [String] The ID of the sandbox
    attr_accessor :id

    # @return [String] The organization ID of the sandbox
    attr_accessor :organization_id

    # @return [String] The snapshot used for the sandbox
    attr_accessor :snapshot

    # @return [String] The user associated with the project
    attr_accessor :user

    # @return [Hash<String, String>] Environment variables for the sandbox
    attr_accessor :env

    # @return [Hash<String, String>] Labels for the sandbox
    attr_accessor :labels

    # @return [Boolean] Whether the sandbox http preview is public
    attr_accessor :public

    # @return [Boolean] Whether to block all network access for the sandbox
    attr_accessor :network_block_all

    # @return [String] Comma-separated list of allowed CIDR network addresses for the sandbox
    attr_accessor :network_allow_list

    # @return [String] The target environment for the sandbox
    attr_accessor :target

    # @return [Float] The CPU quota for the sandbox
    attr_accessor :cpu

    # @return [Float] The GPU quota for the sandbox
    attr_accessor :gpu

    # @return [Float] The memory quota for the sandbox
    attr_accessor :memory

    # @return [Float] The disk quota for the sandbox
    attr_accessor :disk

    # @return [DaytonaApiClient::SandboxState] The state of the sandbox
    attr_accessor :state

    # @return [DaytonaApiClient::SandboxDesiredState] The desired state of the sandbox
    attr_accessor :desired_state

    # @return [String] The error reason of the sandbox
    attr_accessor :error_reason

    # @return [String] The state of the backup
    attr_accessor :backup_state

    # @return [String] The creation timestamp of the last backup
    attr_accessor :backup_created_at

    # @return [Float] Auto-stop interval in minutes (0 means disabled)
    attr_accessor :auto_stop_interval

    # @return [Float] Auto-archive interval in minutes
    attr_accessor :auto_archive_interval

    # @return [Float] Auto-delete interval in minutes
    # (negative value means disabled, 0 means delete immediately upon stopping)
    attr_accessor :auto_delete_interval

    # @return [String] The domain name of the runner
    attr_accessor :runner_domain

    # @return [Array<DaytonaApiClient::SandboxVolume>] Array of volumes attached to the sandbox
    attr_accessor :volumes

    # @return [DaytonaApiClient::BuildInfo] Build information for the sandbox
    attr_accessor :build_info

    # @return [String] The creation timestamp of the sandbox
    attr_accessor :created_at

    # @return [String] The last update timestamp of the sandbox
    attr_accessor :updated_at

    # @return [String] The version of the daemon running in the sandbox
    attr_accessor :daemon_version

    # @return [Daytona::Config]
    attr_reader :config

    # @return [DaytonaApiClient::SandboxApi]
    attr_reader :sandbox_api

    # @params sandbox_dto [DaytonaApiClient::Sandbox]
    # @params config [Daytona::Config]
    # @params sandbox_api [DaytonaApiClient::SandboxApi]
    def initialize(sandbox_dto:, config:, sandbox_api:)
      process_response(sandbox_dto)
      @config = config
      @sandbox_api = sandbox_api
    end

    # @return [void]
    def delete
      sandbox_api.delete_sandbox(id, true)
      refresh
    end

    private

    # @return [void]
    def refresh = process_response(sandbox_api.get_sandbox(id))

    # @params sandbox_dto [DaytonaApiClient::Sandbox]
    # @return [void]
    def process_response(sandbox_dto) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      self.id = sandbox_dto.id
      self.organization_id = sandbox_dto.organization_id
      self.snapshot = sandbox_dto.snapshot
      self.user = sandbox_dto.user
      self.env = sandbox_dto.env
      self.labels = sandbox_dto.labels
      self.public = sandbox_dto.public
      self.target = sandbox_dto.target
      self.cpu = sandbox_dto.cpu
      self.gpu = sandbox_dto.gpu
      self.memory = sandbox_dto.memory
      self.disk = sandbox_dto.disk
      self.state = sandbox_dto.state
      self.desired_state = sandbox_dto.desired_state
      self.error_reason = sandbox_dto.error_reason
      self.backup_state = sandbox_dto.backup_state
      self.backup_created_at = sandbox_dto.backup_created_at
      self.auto_stop_interval = sandbox_dto.auto_stop_interval
      self.auto_archive_interval = sandbox_dto.auto_archive_interval
      self.auto_delete_interval = sandbox_dto.auto_delete_interval
      self.runner_domain = sandbox_dto.runner_domain
      self.volumes = sandbox_dto.volumes
      self.build_info = sandbox_dto.build_info
      self.created_at = sandbox_dto.created_at
      self.updated_at = sandbox_dto.updated_at
      self.daemon_version = sandbox_dto.daemon_version
    end
  end
end
