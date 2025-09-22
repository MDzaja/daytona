# frozen_string_literal: true

RSpec.describe Daytona::Sandbox do
  include TestHelpers

  subject(:sandbox) { described_class.new(sandbox_dto:, config: daytona.config, sandbox_api: daytona.sandbox_api) }

  let(:sandbox_dto) { DaytonaApiClient::Sandbox.build_from_hash(sandbox_response_data) }

  let(:daytona) { Daytona::Daytona.new }

  describe '#delete' do
    it 'performs delete request and refreshes data', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      updated_at = Time.now.to_s
      del_stub = stub_request(:delete, 'https://app.daytona.io/api/sandbox/0xff?force=true')
      get_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(
          updatedAt: updated_at,
          state: DaytonaApiClient::SandboxState::DESTROYING
        ),
        status: 200,
        headers: {}
      )
      sandbox.delete

      expect(del_stub).to have_been_requested
      expect(get_stub).to have_been_requested

      expect(sandbox).to have_attributes(
        updated_at:,
        state: DaytonaApiClient::SandboxState::DESTROYING
      )
    end
  end
end
