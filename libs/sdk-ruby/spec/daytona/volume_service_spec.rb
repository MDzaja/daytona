# frozen_string_literal: true

RSpec.describe Daytona::VolumeService do
  include TestHelpers

  let(:service) { daytona.volume }

  let(:daytona) { Daytona::Daytona.new }

  describe '#create' do
    it 'creates volume', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      now = Time.now.to_s
      stub = stub_request(:post, 'https://app.daytona.io/api/volumes')
             .with(body: JSON.dump(name: 'data'))
             .to_return(body: volume_response(createdAt: now, updatedAt: now,
                                              lastUsedAt: now), headers: {}, status: 200)

      volume = service.create('data')
      expect(volume).to have_attributes(
        id: '0x34',
        name: 'data',
        organization_id: '1',
        state: DaytonaApiClient::VolumeState::READY,
        created_at: now,
        updated_at: now,
        last_used_at: now,
        error_reason: nil
      )
      expect(stub).to have_been_requested
    end
  end

  describe '#delete' do
    let(:volume) do
      now = Time.now.to_s
      Daytona::Volume.new(
        DaytonaApiClient::VolumeDto.new(
          id: '0x33',
          name: 'data',
          organization_id: '1',
          state: DaytonaApiClient::VolumeState::READY,
          created_at: now,
          updated_at: now,
          last_used_at: now
        )
      )
    end

    it 'deletes volume', :aggregate_failures do
      stub = stub_request(:delete, 'https://app.daytona.io/api/volumes/0x33')

      service.delete(volume)
      expect(stub).to have_been_requested
    end
  end

  describe '#get' do
    it 'gets volume by name', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      now = Time.now.to_s
      stub = stub_request(:get, 'https://app.daytona.io/api/volumes/by-name/data')
             .to_return(body: volume_response(createdAt: now, updatedAt: now,
                                              lastUsedAt: now), headers: {}, status: 200)

      volume = service.get(name: 'data')
      expect(volume).to have_attributes(
        id: '0x34',
        name: 'data',
        organization_id: '1',
        state: DaytonaApiClient::VolumeState::READY,
        created_at: now,
        updated_at: now,
        last_used_at: now
      )
      expect(stub).to have_been_requested
    end

    it "creates new volume when name doesn't exist and create is requested", :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      now = Time.now.to_s
      get_stub = stub_request(:get, 'https://app.daytona.io/api/volumes/by-name/data')
                 .to_return(
                   body: to_json(
                     statusCode: 404,
                     timestamp: '2025-09-24T07:32:32.108Z',
                     path: '/api/volumes/by-name/data',
                     error: 'Not Found', message: 'Volume with name data not found'
                   ), headers: {}, status: 404
                 )
      create_stub = stub_request(:post, 'https://app.daytona.io/api/volumes')
                    .with(body: JSON.dump(name: 'data'))
                    .to_return(body: volume_response(createdAt: now, updatedAt: now,
                                                     lastUsedAt: now), headers: {}, status: 200)

      volume = service.get(name: 'data', create: true)
      expect(volume).to have_attributes(
        id: '0x34',
        name: 'data',
        organization_id: '1',
        state: DaytonaApiClient::VolumeState::READY,
        created_at: now,
        updated_at: now,
        last_used_at: now
      )
      expect(get_stub).to have_been_requested
      expect(create_stub).to have_been_requested
    end

    it "fails when name doesn't exist and creation 't requested", :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      stub = stub_request(:get, 'https://app.daytona.io/api/volumes/by-name/data')
             .to_return(
               body: to_json(
                 statusCode: 404,
                 timestamp: '2025-09-24T07:32:32.108Z',
                 path: '/api/volumes/by-name/data',
                 error: 'Not Found',
                 message: 'Volume with name data not found'
               ),
               headers: {}, status: 404
             )

      expect { service.get(name: 'data') }.to raise_error(DaytonaApiClient::ApiError)
      expect(stub).to have_been_requested
    end
  end

  describe '#list' do
    it 'lists all volumes', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      now = Time.now.to_s
      stub = stub_request(:get, 'https://app.daytona.io/api/volumes')
             .to_return(
               body: to_json([volume_response_data(createdAt: now, updatedAt: now, lastUsedAt: now)]),
               headers: {}, status: 200
             )

      volumes = service.list
      expect(volumes).to match_array(
        an_object_having_attributes(
          id: '0x34',
          name: 'data',
          organization_id: '1',
          state: DaytonaApiClient::VolumeState::READY,
          created_at: now,
          updated_at: now,
          last_used_at: now
        )
      )
      expect(stub).to have_been_requested
    end
  end
end
