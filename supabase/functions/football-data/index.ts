import { createClient } from "npm:@supabase/supabase-js@2";

const apiBaseUrl = "https://v3.football.api-sports.io/";

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function isIsoDate(value: string | null): boolean {
  return value != null && /^\d{4}-\d{2}-\d{2}$/.test(value);
}

Deno.serve(async (request) => {
  if (request.method !== "GET") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const authorization = request.headers.get("authorization");
  if (!authorization) return json({ error: "authentication_required" }, 401);
  const authClient = createClient(
    supabaseUrl,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { authorization } }, auth: { persistSession: false } },
  );
  const { data: authData, error: authError } = await authClient.auth.getUser();
  if (authError || !authData.user) return json({ error: "invalid_session" }, 401);

  const supabase = createClient(
    supabaseUrl,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const incoming = new URL(request.url);
  if (incoming.searchParams.get("endpoint") !== "fixtures") {
    return json({ error: "endpoint_not_allowed" }, 400);
  }

  const fixtureId = incoming.searchParams.get("id");
  const league = incoming.searchParams.get("league");
  const season = incoming.searchParams.get("season");
  const from = incoming.searchParams.get("from");
  const to = incoming.searchParams.get("to");

  if (fixtureId != null) {
    if (!/^\d{1,20}$/.test(fixtureId)) return json({ error: "invalid_fixture" }, 400);
    const { data: registeredMatch } = await supabase
      .from("match_registry")
      .select("provider_match_id")
      .eq("provider_match_id", fixtureId)
      .maybeSingle();
    if (registeredMatch == null) return json({ error: "fixture_not_registered" }, 404);
  } else {
    if (
      league !== "203" ||
      !/^\d{4}$/.test(season ?? "") ||
      !isIsoDate(from) ||
      !isIsoDate(to)
    ) {
      return json({ error: "invalid_fixture_query" }, 400);
    }
    const rangeDays = (Date.parse(to!) - Date.parse(from!)) / 86_400_000;
    if (rangeDays < 0 || rangeDays > 31) {
      return json({ error: "date_range_too_large" }, 400);
    }
    const today = new Date();
    today.setUTCHours(0, 0, 0, 0);
    const earliest = today.getTime() - 2 * 86_400_000;
    const latest = today.getTime() + 31 * 86_400_000;
    if (Date.parse(from!) < earliest || Date.parse(to!) > latest) {
      return json({ error: "date_range_not_allowed" }, 400);
    }
  }

  const upstreamQuery = fixtureId != null
    ? { id: fixtureId }
    : {
        league: league!,
        season: season!,
        from: from!,
        to: to!,
        timezone: "Europe/Istanbul",
      };
  const cacheKey = `fixtures:${Object.entries(upstreamQuery)
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([key, value]) => `${key}=${value}`)
    .join("&")}`;

  const { data: cached } = await supabase
    .from("football_api_cache")
    .select("response")
    .eq("cache_key", cacheKey)
    .gt("expires_at", new Date().toISOString())
    .maybeSingle();
  if (cached != null) return json(cached.response);

  const apiKey = Deno.env.get("FOOTBALL_API_KEY");
  if (!apiKey) return json({ error: "provider_not_configured" }, 503);

  const upstreamUrl = new URL("fixtures", apiBaseUrl);
  for (const [key, value] of Object.entries(upstreamQuery)) {
    upstreamUrl.searchParams.set(key, value);
  }
  const upstream = await fetch(upstreamUrl, {
    headers: { "x-apisports-key": apiKey },
  });
  if (!upstream.ok) return json({ error: "provider_unavailable" }, 502);

  const payload = await upstream.json();
  if (
    (Array.isArray(payload.errors) && payload.errors.length > 0) ||
    (payload.errors && Object.keys(payload.errors).length > 0)
  ) {
    return json({ error: "provider_rejected_request" }, 502);
  }

  const registryRows = (payload.response ?? [])
    .filter((item: Record<string, unknown>) => item?.fixture && item?.league)
    .map((item: Record<string, any>) => ({
      provider_match_id: String(item.fixture.id),
      league_provider_id: String(item.league.id),
      kickoff_time: item.fixture.date ?? null,
      status: item.fixture.status?.short ?? null,
      last_seen_at: new Date().toISOString(),
    }));
  if (registryRows.length > 0) {
    const { error: registryError } = await supabase
      .from("match_registry")
      .upsert(registryRows, { onConflict: "provider_match_id" });
    if (registryError) return json({ error: "match_registry_failed" }, 500);
  }

  const ttlSeconds = fixtureId == null ? 60 : 15;
  await supabase.from("football_api_cache").upsert({
    cache_key: cacheKey,
    response: payload,
    expires_at: new Date(Date.now() + ttlSeconds * 1000).toISOString(),
  });
  await supabase
    .from("football_api_cache")
    .delete()
    .lt("expires_at", new Date(Date.now() - 86_400_000).toISOString());
  return json(payload);
});
