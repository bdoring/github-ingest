require 'rails_helper'

RSpec.describe Github::Processors::PushEventProcessor do
  subject(:processor) { described_class.new }
  let(:payload) do
    {
      'id' => '12345',
      'type' => 'PushEvent',
      'repo' => { 'id' => 678, 'name' => 'test/repo' },
      'actor' => { 'id' => 910, 'url' => 'https://api.github.com/users/test_actor' },
      'payload' => { 'push_id' => 111, 'ref' => 'refs/heads/main', 'head' => 'abcdef', 'before' => '123456' }
    }
  end

  before do
    allow(Github::EnrichmentService).to receive(:find_or_fetch_actor).and_return(Actor.new(github_id: 910))
    allow(Github::EnrichmentService).to receive(:find_or_fetch_repository).and_return(Repository.new(github_id: 678))

    # Silence logs during tests
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)
    allow(Rails.logger).to receive(:error)
  end

  describe '#call' do
    context 'when payload is valid' do
      it 'creates a PushEvent record' do
        expect { processor.call(payload) }.to change(PushEvent, :count).by(1)
      end

      it 'persists the event' do
        processor.call(payload)
        push_event = PushEvent.last
        expect(push_event.github_event_id).to eq('12345')
        expect(push_event.data).to eq(payload)
        expect(push_event.github_repository_id).to eq(678)
        expect(push_event.github_push_id).to eq(111)
        expect(push_event.ref).to eq('refs/heads/main')
        expect(push_event.head).to eq('abcdef')
        expect(push_event.before).to eq('123456')
      end

      it 'enriches data with actor and repository' do
        processor.call(payload)
        expect(Github::EnrichmentService).to have_received(:find_or_fetch_actor).with(payload['actor'])
        expect(Github::EnrichmentService).to have_received(:find_or_fetch_repository).with(payload['repo'])
      end

      it 'logs a success message' do
        processor.call(payload)
        expect(Rails.logger).to have_received(:info).with('PushEventProcessor: Persisted event 12345')
      end
    end

    context 'when payload is a duplicate' do
      before do
        PushEvent.create!(github_event_id: '12345', data: { 'some' => 'data' })
      end

      it 'does not create a new PushEvent record' do
        expect { processor.call(payload) }.not_to change(PushEvent, :count)
      end

      it 'logs a skip message' do
        processor.call(payload)
        expect(Rails.logger).to have_received(:info).with('PushEventProcessor: Duplicate event skipped: 12345')
      end
    end

    context 'when payload is not a Hash' do
      it 'does not create a new PushEvent record' do
        expect { processor.call('not a hash') }.not_to change(PushEvent, :count)
      end
    end
  end
end
