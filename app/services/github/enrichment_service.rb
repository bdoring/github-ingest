module Github
  class EnrichmentService
    def self.find_or_fetch_actor(actor_payload)
      find_or_fetch_resource(
        model: ::Actor,
        payload: actor_payload,
        resource_name: 'Actor'
      )
    end

    def self.find_or_fetch_repository(repo_payload)
      find_or_fetch_resource(
        model: ::Repository,
        payload: repo_payload,
        resource_name: 'Repository'
      )
    end

    # private class methods
    class << self
      private

      def find_or_fetch_resource(model:, payload:, resource_name:)
        return nil unless payload

        github_id = payload['id']

        # High-level policy: Find existing OR fetch new
        find_in_db(model, github_id) || fetch_and_create(model, github_id, payload['url'])
      rescue StandardError => e
        Rails.logger.error("EnrichmentService Error (#{resource_name} #{github_id}): #{e.message}")
        nil
      end

      def find_in_db(model, github_id)
        Rails.logger.info("EnrichmentService: Looking up #{model.name} with GitHub ID #{github_id}")
        model.find_by(github_id: github_id)
      end

      def fetch_and_create(model, github_id, url)
        Rails.logger.info("EnrichmentService: Fetching #{model.name} data from GitHub for ID #{github_id} at URL #{url}")
        data = GithubClient.new.fetch_resource(url)
        return nil unless data

        create_record(model, github_id, data)
      end

      def create_record(model, github_id, data)
        Rails.logger.info("EnrichmentService: Creating #{model.name} with GitHub ID #{github_id}")
        model.create!(github_id: github_id, data: data)
      rescue ActiveRecord::RecordNotUnique
        # Handle race condition: if created concurrently, just return the existing one
        find_in_db(model, github_id)
      end
    end
  end
end
