require 'rails_helper'

RSpec.describe Github::EnrichmentService do
  let(:client) { instance_double(GithubClient) }
  subject(:enrichment_service) { described_class }

  let(:actor_payload) { { 'id' => 123, 'url' => 'https://api.github.com/users/test_actor' } }
  let(:repo_payload) { { 'id' => 456, 'url' => 'https://api.github.com/repos/test/repo' } }

  before do
    allow(GithubClient).to receive(:new).and_return(client)
    allow(client).to receive(:fetch_resource).and_return({})

    # Silence logs during tests
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)
    allow(Rails.logger).to receive(:error)
  end

  describe '.find_or_fetch_actor' do
    context 'when actor exists in the database' do
      let!(:existing_actor) { Actor.create!(github_id: 123, data: { 'login' => 'existing' }) }

      it 'returns the existing actor' do
        expect(enrichment_service.find_or_fetch_actor(actor_payload)).to eq(existing_actor)
      end

      it 'does not call the GithubClient' do
        enrichment_service.find_or_fetch_actor(actor_payload)
        expect(client).not_to have_received(:fetch_resource)
      end
    end

    context 'when actor does not exist in the database' do
      before do
        allow(client).to receive(:fetch_resource).and_return({ 'login' => 'new_actor' })
      end

      it 'fetches actor data from Github and creates a new actor' do
        expect {
          enrichment_service.find_or_fetch_actor(actor_payload)
        }.to change(Actor, :count).by(1)
      end

      it 'returns the new actor' do
        actor = enrichment_service.find_or_fetch_actor(actor_payload)
        expect(actor.github_id).to eq(123)
        expect(actor.data).to eq({ 'login' => 'new_actor' })
      end
    end

    context 'when actor_payload is nil' do
      it 'returns nil' do
        expect(enrichment_service.find_or_fetch_actor(nil)).to be_nil
      end

      it 'does not call the GithubClient' do
        enrichment_service.find_or_fetch_actor(nil)
        expect(client).not_to have_received(:fetch_resource)
      end
    end

    context 'when GithubClient fetch_resource fails' do
      let(:error) { StandardError.new('I am an error!') }
      before do
        allow(client).to receive(:fetch_resource).and_raise(error)
      end
      it 'logs an error' do
        enrichment_service.find_or_fetch_actor(actor_payload)
        expect(Rails.logger).to have_received(:error).with(/EnrichmentService Error \(Actor 123\)/)
      end
    end
  end

  describe '.find_or_fetch_repository' do
    context 'when repo exists in the database' do
      let!(:existing_repo) { Repository.create!(github_id: 456, data: { 'name' => 'existing_repo' }) }

      it 'returns the existing repo' do
        expect(enrichment_service.find_or_fetch_repository(repo_payload)).to eq(existing_repo)
      end

      it 'does not call the GithubClient' do
        enrichment_service.find_or_fetch_repository(repo_payload)
        expect(client).not_to have_received(:fetch_resource)
      end
    end

    context 'when repo does not exist in the database' do
      before do
        allow(client).to receive(:fetch_resource).and_return({ 'name' => 'new_repo' })
      end

      it 'fetches repo data from Github and creates a new repo' do
        expect {
          enrichment_service.find_or_fetch_repository(repo_payload)
        }.to change(Repository, :count).by(1)
      end

      it 'returns the new repo' do
        repo = enrichment_service.find_or_fetch_repository(repo_payload)
        expect(repo.github_id).to eq(456)
        expect(repo.data).to eq({ 'name' => 'new_repo' })
      end
    end

    context 'when repo_payload is nil' do
      it 'returns nil' do
        expect(enrichment_service.find_or_fetch_repository(nil)).to be_nil
      end
    end

    context 'when GithubClient fetch_resource fails' do
      let(:error) { StandardError.new('I am an error!') }
      before do
        allow(client).to receive(:fetch_resource).and_raise(error)
      end

      it 'logs an error' do
        enrichment_service.find_or_fetch_repository(repo_payload)
        expect(Rails.logger).to have_received(:error).with(/EnrichmentService Error \(Repository 456\)/)
      end
    end
  end
end
