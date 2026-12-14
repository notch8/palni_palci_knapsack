# frozen_string_literal: true

# OVERRIDE Hyrax 5.3.0 ValkyrieCreateDerivativesJob#perform: closes the stored file once the derivatives are made,
#   deleting the local copy StreamFile#disk_path downloads. Runs inside Hyku's ValkyrieCreateDerivativesJobDecorator,
#   which routes audio and video to the auxiliary queue first.
#   Remove once Hyku includes samvera/hyrax#7782.
module HykuKnapsack
  module ValkyrieCreateDerivativesJobDecorator
    def perform(file_set_id, file_id, _filepath = nil)
      file_metadata = Hyrax.custom_queries.find_file_metadata_by(id: file_id)
      return if file_metadata.video? && !Hyrax.config.enable_ffmpeg

      file = Hyrax.storage_adapter.find_by(id: file_metadata.file_identifier)
      Hyrax::DerivativeService.for(file_metadata).create_derivatives(file.disk_path)
      reindex_parent(file_set_id)
    ensure
      file&.close
    end
  end
end

ValkyrieCreateDerivativesJob.prepend(HykuKnapsack::ValkyrieCreateDerivativesJobDecorator)
