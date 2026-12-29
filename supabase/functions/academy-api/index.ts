import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Content-Type": "application/json",
};
const respond = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: corsHeaders });
const readBody = async (req: Request) => {
  if (req.method === "GET") return Object.fromEntries(new URL(req.url).searchParams.entries());
  try { return await req.json(); } catch { return null; }
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "GET" && req.method !== "POST") return respond({ error: "Method not allowed." }, 405);
  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceKey) return respond({ error: "Academy API is not configured." }, 500);
  const body = await readBody(req);
  if (!body || typeof body !== "object") return respond({ error: "Invalid request body." }, 400);
  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const action = String((body as Record<string, unknown>).action || "");
  const publicActions = new Set(["list_public", "get_public"]);
  let user: { id: string } | null = null;
  if (!publicActions.has(action)) {
    const authorization = req.headers.get("Authorization") || "";
    const token = authorization.replace(/^Bearer\s+/i, "").trim();
    if (!token) return respond({ error: "Sign in to contribute to Academy." }, 401);
    const verifier = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data, error } = await verifier.auth.getUser(token);
    if (error || !data.user) return respond({ error: "Your session is invalid or has expired. Please sign in again." }, 401);
    user = { id: data.user.id };
  }
  const rpc = async (name: string, args: Record<string, unknown> = {}) => {
    const { data, error } = await admin.rpc(name, args);
    if (error) throw new Error(error.message || "Academy request failed.");
    return data;
  };
  try {
    switch (action) {
      case "list_public":
        return respond({ resources: await rpc("academy_public_list", { p_type: body.type || null, p_query: body.query || null, p_language: body.language || null, p_limit: Number(body.limit || 50) }) || [] });
      case "get_public": {
        const data = await rpc("academy_public_resource", { p_reference_code: String(body.referenceCode || ""), p_language: String(body.language || "en") });
        if (!data) return respond({ error: "This resource is not available in the requested language." }, 404);
        return respond({ resource: data });
      }
      case "create_page": {
        const data = await rpc("academy_create_page", { p_user_id: user!.id, p_resource_type: String(body.resourceType || ""), p_language: String(body.language || "en"), p_title: String(body.title || ""), p_summary: String(body.summary || ""), p_body_markdown: String(body.bodyMarkdown || "") });
        const { data: employee } = await admin.from("employees").select("user_id").eq("user_id", user!.id).eq("active", true).maybeSingle();
        return respond({ contribution: data, employeeVerified: !!employee });
      }
      case "save_draft":
        return respond({ contribution: await rpc("academy_save_draft", { p_user_id: user!.id, p_version_id: String(body.versionId || ""), p_title: String(body.title || ""), p_summary: String(body.summary || ""), p_body_markdown: String(body.bodyMarkdown || "") }) });
      case "submit_draft":
        return respond({ contribution: await rpc("academy_submit_draft", { p_user_id: user!.id, p_version_id: String(body.versionId || "") }) });
      case "suggest_revision":
        return respond({ contribution: await rpc("academy_suggest_revision", { p_user_id: user!.id, p_resource_id: String(body.resourceId || ""), p_language: String(body.language || "en"), p_title: String(body.title || ""), p_summary: String(body.summary || ""), p_body_markdown: String(body.bodyMarkdown || "") }) });
      case "my_contributions": {
        const contributions = await rpc("academy_my_contributions", { p_user_id: user!.id });
        const { data: employee } = await admin.from("employees").select("user_id").eq("user_id", user!.id).eq("active", true).maybeSingle();
        return respond({ contributions: contributions || [], employeeVerified: !!employee });
      }
      case "review_queue":
        return respond({ submissions: await rpc("academy_review_queue", { p_reviewer_id: user!.id }) || [] });
      case "review_submission":
        return respond({ result: await rpc("academy_review_submission", { p_reviewer_id: user!.id, p_version_id: String(body.versionId || ""), p_decision: String(body.decision || ""), p_note: String(body.note || "") }) });
      default:
        return respond({ error: "Unknown Academy action." }, 400);
    }
  } catch (error) {
    const message = error instanceof Error ? error.message : "Academy request failed.";
    const forbidden = /editorial_access_required/.test(message);
    return respond({ error: forbidden ? "You do not have editorial access." : message }, forbidden ? 403 : 400);
  }
});