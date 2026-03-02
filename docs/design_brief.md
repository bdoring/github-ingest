# Design Brief: GitHub Event Ingestion Service

## 1. Problem Framing
Build a reliable, unattended service to ingest public `PushEvent` data from GitHub's API, respecting rate limits (60 req/hr) and ensuring data integrity.

## 2. Implementation Decisions & Trade-offs

### Story 1: Ingest GitHub Push Events
- **Architecture:** Orchestrator (`IngestionService`) -> Processor pattern to separate I/O from business logic.
- **Idempotency:** Unique database index on `github_event_id` prevents duplicates.
- **Rate Limiting:** Scheduled cron every minute maximizes the unauthenticated rate limit.

### Story 2: Persist Raw and Structured Data
- **Column Naming:**
    - **`data` (jsonb):** Renamed from `payload` to avoid confusion with the nested `payload` object in the GitHub event.
    - **`github_*` Prefix:** External IDs (`github_repository_id`, `github_push_id`) are prefixed to distinguish them from internal foreign keys.
    - **Git Terms:** `ref`, `head`, `before` remain unprefixed as they are universal Git concepts.
- **Resilience (Nullability):** Structured columns are **nullable**. We depend on an external API; if a field is missing, we persist the record with raw `data` rather than rejecting it to prevent data loss.