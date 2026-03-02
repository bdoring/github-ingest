require 'rails_helper'

RSpec.describe RateLimit, type: :model do
  describe '.global' do
    it 'returns the singleton record' do
      expect(RateLimit.global).to be_a(RateLimit)
      expect(RateLimit.global.key).to eq(RateLimit::GITHUB_PUBLIC_KEY)
    end

    it 'is idempotent' do
      limit1 = RateLimit.global
      limit2 = RateLimit.global
      expect(limit1.id).to eq(limit2.id)
    end
  end

  describe '#limited?' do
    it 'returns true if reset_at is in the future' do
      rate_limit = RateLimit.new(reset_at: 1.minute.from_now)
      expect(rate_limit).to be_limited
    end

    it 'returns false if reset_at is in the past' do
      rate_limit = RateLimit.new(reset_at: 1.minute.ago)
      expect(rate_limit).not_to be_limited
    end

    it 'returns false if reset_at is nil' do
      rate_limit = RateLimit.new(reset_at: nil)
      expect(rate_limit).not_to be_limited
    end
  end

  describe '#update_from_response' do
    let(:rate_limit) { RateLimit.create!(key: 'test_limit') }
    let(:reset_time) { Time.now.to_i + 3600 }
    
    # Mocking a Net::HTTPResponse-like object
    let(:response) { double('response') }

    before do
      allow(response).to receive(:[]) .with('x-ratelimit-remaining').and_return(remaining_header)
      allow(response).to receive(:[]) .with('x-ratelimit-reset').and_return(reset_header)
      allow(response).to receive(:code).and_return(status_code)
    end

    context 'when rate limit is exhausted (403)' do
      let(:status_code) { '403' }
      let(:remaining_header) { '0' }
      let(:reset_header) { reset_time.to_s }

      it 'sets reset_at' do
        rate_limit.update_from_response(response)
        expect(rate_limit.reload.reset_at.to_i).to eq(reset_time)
      end
    end

    context 'when rate limit is exhausted (200 but 0 remaining)' do
      let(:status_code) { '200' }
      let(:remaining_header) { '0' }
      let(:reset_header) { reset_time.to_s }

      it 'sets reset_at proactively' do
        rate_limit.update_from_response(response)
        expect(rate_limit.reload.reset_at.to_i).to eq(reset_time)
      end
    end

    context 'when rate limit is healthy' do
      let(:status_code) { '200' }
      let(:remaining_header) { '55' }
      let(:reset_header) { reset_time.to_s }

      it 'clears reset_at' do
        rate_limit.update!(reset_at: 1.hour.from_now)
        rate_limit.update_from_response(response)
        expect(rate_limit.reload.reset_at).to be_nil
      end

      it 'updates remaining_requests' do
        rate_limit.update_from_response(response)
        expect(rate_limit.reload.remaining_requests).to eq(55)
      end
    end
  end
end
