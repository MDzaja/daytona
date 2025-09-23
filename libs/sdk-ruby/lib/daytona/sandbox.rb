# frozen_string_literal: true

require 'timeout'

module Daytona
  class Sandbox # rubocop:disable Metrics/ClassLength
    DEFAULT_TIMEOUT = 60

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

    # Starts the Sandbox and waits for it to be ready.
    #
    # @param timeout [Numeric] Maximum wait time in seconds (defaults to 60 s).
    # @return [void]
    def start(timeout = DEFAULT_TIMEOUT)
      with_timeout(
        timeout:,
        message: "Sandbox #{id} failed to become ready within the #{timeout} seconds timeout period",
        setup: proc { process_response(sandbox_api.start_sandbox(id)) }
      ) { wait_for_states(operation: OPERATION_START, target_states: [DaytonaApiClient::SandboxState::STARTED]) }
    end

    # Stops the Sandbox and waits for it to be stopped.
    #
    # @param timeout [Numeric] Maximum wait time in seconds (defaults to 60 s).
    # @return [void]
    def stop(timeout = DEFAULT_TIMEOUT) # rubocop:disable Metrics/MethodLength
      with_timeout(
        timeout:,
        message: "Sandbox #{id} failed to become stopped within the #{timeout} seconds timeout period",
        setup: proc {
          sandbox_api.stop_sandbox(id)
          refresh
        }
      ) do
        wait_for_states(
          operation: OPERATION_STOP,
          target_states: [DaytonaApiClient::SandboxState::STOPPED, DaytonaApiClient::SandboxState::DESTROYED]
        )
      end
    end

    # Refresh the Sandbox data from the API.
    #
    # @return [void]
    def refresh = process_response(sandbox_api.get_sandbox(id))

    # Sets labels for the Sandbox.
    #
    # @param labels [Hash<String, String>]
    # @return [Hash<String, String>]
    def replace_labels(labels)
      self.labels = sandbox_api.replace_labels(id, DaytonaApiClient::SandboxLabels.build_from_hash(labels:)).labels
    end

    # Archives the sandbox, making it inactive and preserving its state. When sandboxes are
    # archived, the entire filesystem state is moved to cost-effective object storage, making it
    # possible to keep sandboxes available for an extended period. The tradeoff between archived
    # and stopped states is that starting an archived sandbox takes more time, depending on its size.
    # Sandbox must be stopped before archiving.
    #
    # @return [void]
    def archive
      sandbox_api.archive_sandbox(id)
      refresh
    end

    private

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

    # Monitors block not to exceed max execution time.
    #
    # @param setup [#call, Nil] Optional setup block
    # @param timeout [Numeric] Maximum wait time in seconds (defaults to 60 s)
    # @param message [String] Error message
    # @return [void]
    # @raise [Daytona::Sdk::Error]
    def with_timeout(message:, setup:, timeout: DEFAULT_TIMEOUT, &)
      start_at = Time.now
      setup&.call

      Timeout.timeout(
        setup ? [NO_TIMEOUT, timeout - (Time.now - start_at)].max : timeout,
        Sdk::Error,
        message,
        &
      )
    end

    # Waits for the Sandbox to reach the one of the target states. Polls the Sandbox status until it
    # reaches the one of the target states or encounters an error. It will wait up to 60 seconds
    # for the Sandbox to reach one of the target states.
    #
    # @param operation [#to_s] Operation name for error message
    # @param target_states [Array<DaytonaApiClient::SandboxState>] List of the target states
    # @return [void]
    # @raise [Daytona::Sdk::Error]
    def wait_for_states(operation:, target_states:)
      loop do
        case state
        when *target_states then return
        when DaytonaApiClient::SandboxState::ERROR, DaytonaApiClient::SandboxState::BUILD_FAILED
          raise Sdk::Error, "Sandbox #{id} failed to #{operation} with state: #{state}, error reason: #{error_reason}"
        end

        sleep(IDLE_DURATION)
        refresh
      end
    end

    IDLE_DURATION = 0.1
    private_constant :IDLE_DURATION

    NO_TIMEOUT = 0
    private_constant :NO_TIMEOUT

    OPERATION_START = :start
    private_constant :OPERATION_START

    OPERATION_STOP = :stop
    private_constant :OPERATION_STOP
  end
end
