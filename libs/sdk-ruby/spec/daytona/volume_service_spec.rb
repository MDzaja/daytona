# frozen_string_literal: true

RSpec.describe Daytona::VolumeService do
  include TestHelpers

  let(:service) { daytona.volume }

  let(:daytona) { Daytona::Daytona.new }

  describe '#create' do
    it 'creates volume', :aggregate_failures do
      now = Time.now.to_s
      stub = stub_request(:post, 'https://app.daytona.io/api/volumes')
             .with(body: JSON.dump(name: 'data'))
             .to_return(body: volume_response(createdAt: now, updatedAt: now,
                                              lastUsedAt: now), headers: {}, status: 200)

      volume = service.create('data')
      expect(volume).to have_attributes(
        id: '0x34', name: 'data', organization_id: '1', state: 'ready', created_at: now, updated_at: now, last_used_at: now,
        error_reason: nil
      )
      expect(stub).to have_been_requested
    end
  end
end
