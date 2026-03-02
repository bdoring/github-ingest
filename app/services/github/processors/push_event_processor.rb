module Github
  module Processors
    # Handles the persistence of a single 'PushEvent' payload.
    class PushEventProcessor
      def call(payload)
        return unless payload.is_a?(Hash)

        # Attempt to enrich data before creating the event
        actor = Github::EnrichmentService.find_or_fetch_actor(payload['actor'])
        repository = Github::EnrichmentService.find_or_fetch_repository(payload['repo'])

        ::PushEvent.create!(
          github_event_id: payload['id'],
          data: payload,
          github_repository_id: payload.dig('repo', 'id'),
          github_push_id: payload.dig('payload', 'push_id'),
          ref: payload.dig('payload', 'ref'),
          head: payload.dig('payload', 'head'),
          before: payload.dig('payload', 'before'),
          actor: actor,
          repository: repository
        )
        Rails.logger.info("PushEventProcessor: Persisted event #{payload['id']}")
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
        Rails.logger.info("PushEventProcessor: Duplicate event skipped: #{payload['id']}")
      end
    end
  end
end
