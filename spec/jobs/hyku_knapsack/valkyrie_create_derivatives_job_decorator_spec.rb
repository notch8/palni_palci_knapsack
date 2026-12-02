# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HykuKnapsack::ValkyrieCreateDerivativesJobDecorator do
  let(:job) { ValkyrieCreateDerivativesJob.new }
  let(:audio) { false }
  let(:file_metadata) { double('file_metadata', file_identifier: 'shrine://fs/abc', video?: false, audio?: audio) }
  let(:derivative_service) { double('derivative_service', create_derivatives: true) }
  let(:stored_file) { instance_double(Valkyrie::StorageAdapter::StreamFile, disk_path: Pathname.new('/tmp/copy'), close: nil) }

  before do
    allow(Hyrax.custom_queries).to receive(:find_file_metadata_by).with(id: 'fm-1').and_return(file_metadata)
    allow(Hyrax.storage_adapter).to receive(:find_by).with(id: 'shrine://fs/abc').and_return(stored_file)
    allow(Hyrax::DerivativeService).to receive(:for).with(file_metadata).and_return(derivative_service)
    allow(job).to receive(:reindex_parent)
  end

  it 'creates the derivatives from the local copy, reindexes the parent and closes the stored file' do
    job.perform('fs-1', 'fm-1')

    expect(derivative_service).to have_received(:create_derivatives).with(Pathname.new('/tmp/copy'))
    expect(job).to have_received(:reindex_parent).with('fs-1')
    expect(stored_file).to have_received(:close)
  end

  it 'still closes the stored file and lets the error through when creating the derivatives fails' do
    allow(derivative_service).to receive(:create_derivatives).and_raise(RuntimeError, 'convert failed')

    expect { job.perform('fs-1', 'fm-1') }.to raise_error(RuntimeError, 'convert failed')
    expect(stored_file).to have_received(:close)
  end

  context 'with audio' do
    let(:audio) { true }

    it 'is still sent to the auxiliary queue by Hyku before any file is fetched' do
      expect { job.perform('fs-1', 'fm-1') }.to have_enqueued_job(ValkyrieCreateLargeDerivativesJob).with('fs-1', 'fm-1')
      expect(Hyrax.storage_adapter).not_to have_received(:find_by)
    end

    it 'closes the stored file once the auxiliary job makes the derivatives' do
      ValkyrieCreateLargeDerivativesJob.new.tap { |large| allow(large).to receive(:reindex_parent) }.perform('fs-1', 'fm-1')

      expect(derivative_service).to have_received(:create_derivatives)
      expect(stored_file).to have_received(:close)
    end
  end
end
