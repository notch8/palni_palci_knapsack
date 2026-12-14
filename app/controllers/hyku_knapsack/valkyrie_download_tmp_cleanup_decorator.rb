# frozen_string_literal: true

# OVERRIDE Hyrax 5.3.0 Hyrax::DownloadsController#prepare_file_headers_valkyrie, #send_file: deletes the tmpdir copy of a streamed file once the response is sent.
#   Keep: not fixed upstream.
module HykuKnapsack
  module ValkyrieDownloadTmpCleanupDecorator
    private

    def prepare_file_headers_valkyrie(metadata:, file:)
      @valkyrie_stream_file = file if file.is_a?(Valkyrie::StorageAdapter::StreamFile)
      super
    end

    def send_file(path, options = {})
      super
      file = @valkyrie_stream_file
      return unless file && File.dirname(path.to_s) == Dir.tmpdir && path.to_s == file.disk_path.to_s

      response.body = Rack::BodyProxy.new(response.stream) { close_stream_file(file) }
    end

    def close_stream_file(file)
      file.close
    rescue Errno::ENOENT
      nil
    end
  end
end

Hyrax::DownloadsController.prepend(HykuKnapsack::ValkyrieDownloadTmpCleanupDecorator)
