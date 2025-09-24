# frozen_string_literal: true

module Daytona
  class Volume
    # Service for managing Daytona Volumes. Can be used to list, get, create and delete Volumes.
    #
    # @param volumes_api [DaytonaApiClient::VolumesApi]
    def initialize(volumes_api)
      @volumes_api = volumes_api
    end

    private

    # @return [DaytonaApiClient::VolumesApi]
    attr_reader :volumes_api
  end
end
