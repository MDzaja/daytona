# frozen_string_literal: true

module Daytona
  module Util
    def self.demux(line) # rubocop:disable Metrics/MethodLength
      stdout = ''.dup
      stderr = ''.dup

      until line.empty?
        buff = line.start_with?(STDOUT_PREFIX) ? stdout : stderr
        line = line[3..]

        end_index = [
          line.index(STDOUT_PREFIX),
          line.index(STDERR_PREFIX)
        ].compact.min || line.length
        data = line[...end_index]
        buff << data

        line = line[end_index..]
      end

      [stdout, stderr]
    end

    STDOUT_PREFIX = "\x01\x01\01"
    private_constant :STDOUT_PREFIX

    STDERR_PREFIX = "\x02\x02\02"
    private_constant :STDERR_PREFIX
  end
end
