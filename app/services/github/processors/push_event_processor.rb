module Github
  module Processors
    # Handles the persistence of a single 'PushEvent' payload.
    class PushEventProcessor
      def call(payload)
        ::PushEvent.create!(
          github_event_id: payload['id'],
          data: payload
        )
        Rails.logger.info("PushEventProcessor: Persisted event #{payload['id']}")
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
        Rails.logger.info("PushEventProcessor: Duplicate event skipped: #{payload['id']}")
      end
    end
  end
end
