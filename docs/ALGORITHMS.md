# BLACK algorithms — implementation status and target design

Algorithms run server-side. The browser is an untrusted presentation layer and cannot supply authoritative scores, counts, ownership or visibility decisions.

## Feed currently implemented

The initial feed query uses SQL candidate filtering for published/non-deleted posts, audience visibility, followed authors, private-profile follow status, blocks, mutes, community membership and recent impressions. It computes a deterministic first-pass score from relationship strength, topic affinity, freshness and engagement, stores impressions and returns a bounded page. The current implementation is a starting ranking pass, not the complete recommendation system described below.

## Required next feed stages

1. Candidate generation from followed authors, public discovery, followed communities, opted-in interest tags and eligible reposts, with a hard candidate cap.
2. Eligibility filtering for account status, audience, private-profile follow acceptance, blocks both directions, mutes, community membership, moderation restrictions and expiry.
3. Feature calculation for freshness, relationship strength, topic affinity, meaningful engagement, prior impressions, dwell time and negative feedback.
4. Versioned deterministic scoring with logarithmic engagement transforms and time decay.
5. Diversity caps for repeated author/topic frequency, near-duplicates and already-seen content.
6. Stable keyset cursor containing score bucket plus immutable tie-breaker, or a server-side feed snapshot.
7. Feedback learning from impressions, dwell, likes, comments, saves, hides, reports and mutes, with user interest controls.

## Other algorithms

- Trending: time-windowed engagement velocity, unique engaged users, quality weighting and anti-spam penalties; exclude private/ineligible content.
- People suggestions: mutual connections, shared opted-in interests, community overlap and diversity; do not expose private graph data.
- Community suggestions: declared interests, membership quality, freshness and moderation health.
- Search: current implementation is bounded PostgreSQL ILIKE search; weighted full-text search and dedicated search infrastructure remain future improvements.
- Notifications: current implementation persists in-app events and dispatches push according to preferences; priority ranking, deduplication and delivery throttling need further work.
- Spam/abuse: add account-age, rate, repeated-content, report-quality and behavioural anomaly signals. Automated actions must be conservative, logged and appealable.

## Performance rules

Use keyset pagination and `EXPLAIN (ANALYZE, BUFFERS)` on representative data. Add indexes for actual query predicates/orderings. Redis is a cache/coordination layer, never the source of truth. Cache only public or safely partitioned data. Keep total SQLx pool size across Render instances below database connection capacity. Use `FOR UPDATE SKIP LOCKED`, transactional outboxes, bounded retries and idempotency.
