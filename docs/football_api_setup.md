# Football API setup

The MVP adapter targets API-Football v3 while the domain and repository layers remain provider-independent.

## Environment

```env
FOOTBALL_API_SEASON=2026
FOOTBALL_USE_MOCK=false
LIVE_MATCH_POLLING_SECONDS=30
```

- Keep `FOOTBALL_USE_MOCK=true` for local UI testing without quota usage.
- `FOOTBALL_API_SEASON` is the starting year used by API-Football for the competition season. Update it when the season changes.
- The Süper Lig provider ID is `203`; this value lives in the provider/catalog layer, not in UI code.
- Live match detail polling stops automatically when a match is no longer live.
- The default 30-second interval is intentionally slower than the provider's indicative 15-second data refresh to reduce quota usage.

## Production security

Production mobile requests use the authenticated `football-data` Supabase Edge Function. Deploy it normally with JWT verification enabled and set `FOOTBALL_API_KEY` only as a Supabase backend secret:

```sh
supabase functions deploy football-data
supabase secrets set FOOTBALL_API_KEY="..."
```

The Edge Function allows only Süper Lig fixture queries, caps date ranges, and caches fixture lists for 60 seconds and match details for 15 seconds. No football provider key is bundled in Flutter.
