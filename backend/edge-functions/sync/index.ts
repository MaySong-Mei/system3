import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.38.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface SyncOperation {
  kind: string;
  payload: any;
  ts: string;
}

interface SyncRequest {
  clientOpId: string;
  ops: SyncOperation[];
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Get Supabase client with user JWT
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: "Missing authorization header" }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      {
        global: {
          headers: { Authorization: authHeader },
        },
      }
    );

    // Get current user
    const {
      data: { user },
      error: userError,
    } = await supabaseClient.auth.getUser();

    if (userError || !user) {
      return new Response(
        JSON.stringify({ error: "Unauthorized" }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const userId = user.id;

    // Parse request body
    const body: SyncRequest = await req.json();
    const { clientOpId, ops } = body;

    if (!clientOpId || !ops || !Array.isArray(ops)) {
      return new Response(
        JSON.stringify({ error: "Invalid request body" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Check if this operation was already processed (idempotency)
    const { data: existingLog } = await supabaseClient
      .from("sync_log")
      .select("id")
      .eq("user_id", userId)
      .eq("client_op_id", clientOpId)
      .single();

    if (existingLog) {
      return new Response(
        JSON.stringify({ ok: true, processed: 0, idempotent: true }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Process operations
    let processed = 0;
    for (const op of ops) {
      try {
        await processOperation(supabaseClient, userId, op);
        processed++;
      } catch (err) {
        console.error("Error processing operation:", err);
        // Continue processing other ops even if one fails
      }
    }

    // Log this sync operation
    await supabaseClient.from("sync_log").insert({
      user_id: userId,
      client_op_id: clientOpId,
      operation: "batch_sync",
      entity: "multiple",
      status: "ok",
      client_ts: new Date().toISOString(),
    });

    return new Response(
      JSON.stringify({ ok: true, processed, idempotent: false }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (error) {
    console.error("Sync error:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});

async function processOperation(
  client: any,
  userId: string,
  op: SyncOperation
): Promise<void> {
  const { kind, payload } = op;

  switch (kind) {
    case "upsert_session":
      await upsertSession(client, userId, payload);
      break;
    case "delete_session":
      await deleteSession(client, userId, payload);
      break;
    case "upsert_project":
      await upsertProject(client, userId, payload);
      break;
    case "delete_project":
      await deleteProject(client, userId, payload);
      break;
    case "upsert_budget":
      await upsertBudget(client, userId, payload);
      break;
    case "delete_budget":
      await deleteBudget(client, userId, payload);
      break;
    default:
      console.warn("Unknown operation kind:", kind);
  }
}

async function upsertSession(client: any, userId: string, payload: any) {
  const { id, project_id, start_at, end_at, note } = payload;

  if (!id || !project_id || !start_at) {
    throw new Error("Missing required fields for session");
  }

  await client.from("sessions").upsert({
    id,
    user_id: userId,
    project_id,
    start_at,
    end_at: end_at || null,
    note: note || null,
    source: "app",
  });
}

async function deleteSession(client: any, userId: string, payload: any) {
  const { id } = payload;
  if (!id) throw new Error("Missing session id");

  await client
    .from("sessions")
    .delete()
    .eq("id", id)
    .eq("user_id", userId);
}

async function upsertProject(client: any, userId: string, payload: any) {
  const { id, name, color, archived } = payload;

  if (!id || !name) {
    throw new Error("Missing required fields for project");
  }

  await client.from("projects").upsert({
    id,
    user_id: userId,
    name,
    color: color || null,
    archived: archived ?? false,
  });
}

async function deleteProject(client: any, userId: string, payload: any) {
  const { id } = payload;
  if (!id) throw new Error("Missing project id");

  await client
    .from("projects")
    .delete()
    .eq("id", id)
    .eq("user_id", userId);
}

async function upsertBudget(client: any, userId: string, payload: any) {
  const { id, project_id, period, seconds_goal, start_date, end_date } = payload;

  if (!id || !project_id || !period || seconds_goal === undefined) {
    throw new Error("Missing required fields for budget");
  }

  await client.from("budgets").upsert({
    id,
    user_id: userId,
    project_id,
    period,
    seconds_goal,
    start_date: start_date || null,
    end_date: end_date || null,
  });
}

async function deleteBudget(client: any, userId: string, payload: any) {
  const { id } = payload;
  if (!id) throw new Error("Missing budget id");

  await client
    .from("budgets")
    .delete()
    .eq("id", id)
    .eq("user_id", userId);
}
