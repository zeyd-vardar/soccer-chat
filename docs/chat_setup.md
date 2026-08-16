# Match chat setup

Apply Supabase migrations in order, then confirm `messages` is enabled under **Database → Replication → supabase_realtime**.

## Security model

- Clients can select non-deleted messages under RLS but cannot insert, update, or delete rows directly.
- Sends go through `send_match_message(match_id, content)`.
- The function always derives `user_id` from `auth.uid()`.
- Match IDs must be numeric external fixture IDs, 1–20 digits.
- Content is trimmed and limited to 1–300 characters.
- More than two HTTP/`www` links are rejected as a basic URL-spam guard.
- A PostgreSQL advisory transaction lock prevents parallel requests from bypassing cooldown.
- Cooldown is read from the sender's profile and the server-only `chat_rate_limits` table: `free=30`, `premium=5` seconds.

Valid fixture IDs are synchronized by the `football-data` Edge Function into the server-owned `match_registry`. Messages, notification preferences, and football events have foreign keys to that registry, preventing arbitrary numeric room IDs.

## Pagination and Realtime

- Initial history: newest 50 rows, displayed oldest-to-newest.
- Older history: `created_at < oldest_loaded_created_at` cursor, 50 rows per request.
- Realtime subscribes to inserts filtered by exact `match_id`.
- Supabase Realtime reconnect behavior is retained; the UI reports connection errors and new successful events restore connected state.

## Suggested verification

1. Two authenticated clients open different fixtures and never receive each other's messages.
2. Two clients in the same fixture receive inserts immediately.
3. Direct table insert fails for authenticated and anonymous roles.
4. RPC ignores forged `user_id` because it accepts no user ID parameter.
5. Empty, 301-character, malformed match ID, and URL-spam messages fail.
6. Two parallel sends from one free account result in one success and one cooldown error.
7. The 51st message is accessible only after cursor pagination.
8. Scrolling older history preserves position; a new message scrolls only when already near the bottom.
