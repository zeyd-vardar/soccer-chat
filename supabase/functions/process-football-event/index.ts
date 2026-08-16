import { cert, getApps, initializeApp } from "npm:firebase-admin@13/app";
import { getMessaging } from "npm:firebase-admin@13/messaging";
import { createClient } from "npm:@supabase/supabase-js@2";

type SupportedEvent =
  | "goal"
  | "yellow_card"
  | "red_card"
  | "substitution"
  | "match_start"
  | "halftime"
  | "fulltime";

type EventRequest = {
  providerMatchId: string;
  providerEventId: string;
  eventType: SupportedEvent;
  occurredAt: string;
  title?: string;
  body?: string;
  payload?: Record<string, unknown>;
};

const preferenceColumn: Record<SupportedEvent, string> = {
  goal: "goal_enabled",
  yellow_card: "yellow_card_enabled",
  red_card: "red_card_enabled",
  substitution: "substitution_enabled",
  match_start: "match_start_enabled",
  halftime: "halftime_enabled",
  fulltime: "fulltime_enabled",
};

const defaultTitles: Record<SupportedEvent, string> = {
  goal: "⚽ Gol!",
  yellow_card: "🟨 Sarı kart",
  red_card: "🟥 Kırmızı kart",
  substitution: "🔄 Oyuncu değişikliği",
  match_start: "▶️ Maç başladı",
  halftime: "⏸️ İlk yarı sonucu",
  fulltime: "🏁 Maç sonucu",
};

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const ingestSecret = Deno.env.get("EVENT_INGEST_SECRET");
  if (!ingestSecret || request.headers.get("x-event-secret") !== ingestSecret) {
    return json({ error: "unauthorized" }, 401);
  }

  const input = (await request.json()) as EventRequest;
  if (
    !/^\d{1,20}$/.test(input.providerMatchId ?? "") ||
    !input.providerEventId ||
    !Object.hasOwn(preferenceColumn, input.eventType) ||
    !Date.parse(input.occurredAt)
  ) {
    return json({ error: "invalid_event" }, 400);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const serviceAccount = JSON.parse(
    Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON")!,
  );
  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });

  if (getApps().length === 0) {
    initializeApp({ credential: cert(serviceAccount) });
  }

  const { data: insertedEvent, error: eventError } = await supabase
    .from("football_events")
    .insert({
      provider_match_id: input.providerMatchId,
      provider_event_id: input.providerEventId,
      event_type: input.eventType,
      occurred_at: input.occurredAt,
      payload: input.payload ?? {},
    })
    .select("id")
    .single();

  let eventId = insertedEvent?.id as string | undefined;
  const wasDuplicate = eventError?.code === "23505";
  if (wasDuplicate) {
    const { data: existingEvent, error: existingError } = await supabase
      .from("football_events")
      .select("id")
      .eq("provider_match_id", input.providerMatchId)
      .eq("event_type", input.eventType)
      .eq("provider_event_id", input.providerEventId)
      .single();
    if (existingError || !existingEvent) {
      return json({ error: "event_lookup_failed" }, 500);
    }
    eventId = existingEvent.id;
  } else if (eventError) {
    return json({ error: "event_persist_failed", detail: eventError }, 500);
  }
  if (!eventId) return json({ error: "event_persist_failed" }, 500);

  const { data: preferences, error: preferenceError } = await supabase
    .from("notification_preferences")
    .select("user_id")
    .eq("match_id", input.providerMatchId)
    .eq(preferenceColumn[input.eventType], true);
  if (preferenceError) {
    return json({ error: "preference_query_failed" }, 500);
  }

  const userIds = [...new Set((preferences ?? []).map((item) => item.user_id))];
  if (userIds.length === 0) return json({ duplicate: wasDuplicate, sent: 0 });

  const { data: devices, error: deviceError } = await supabase
    .from("user_devices")
    .select("id, fcm_token")
    .in("user_id", userIds);
  if (deviceError) return json({ error: "device_query_failed" }, 500);

  let sent = 0;
  for (const device of devices ?? []) {
    const { data: claimed, error: claimError } = await supabase.rpc(
      "claim_notification_delivery",
      { p_event_id: eventId, p_device_id: device.id },
    );
    if (claimError || claimed !== true) continue;

    try {
      await getMessaging().send({
        token: device.fcm_token,
        notification: {
          title: input.title ?? defaultTitles[input.eventType],
          body: input.body ?? "Maçtaki yeni gelişmeyi görmek için dokunun.",
        },
        data: {
          type: "match_event",
          match_id: input.providerMatchId,
          event_type: input.eventType,
          event_id: input.providerEventId,
        },
        android: {
          priority: "high",
          notification: { channelId: "soccer_chat_events" },
        },
        apns: { payload: { aps: { sound: "default" } } },
      });
      sent++;
      await supabase
        .from("notification_deliveries")
        .update({
          status: "sent",
          completed_at: new Date().toISOString(),
        })
        .eq("event_id", eventId)
        .eq("user_device_id", device.id);
    } catch (error) {
      const errorText = String(error);
      await supabase
        .from("notification_deliveries")
        .update({
          status: "failed",
          completed_at: new Date().toISOString(),
          error_message: errorText.slice(0, 500),
        })
        .eq("event_id", eventId)
        .eq("user_device_id", device.id);
      if (
        errorText.includes("registration-token-not-registered") ||
        errorText.includes("invalid-registration-token")
      ) {
        await supabase.from("user_devices").delete().eq("id", device.id);
      }
    }
  }

  return json({ duplicate: wasDuplicate, sent });
});
