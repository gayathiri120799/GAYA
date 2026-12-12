// Bank Bridge India Aadhaar authentication adapter boundary.
// This endpoint deliberately fails closed until an authorised UIDAI AUA/Sub-AUA
// provider has been contracted and its provider-specific API contract implemented.
// Never accept a client assertion as proof of Aadhaar authentication.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const headers = {
  "Access-Control-Allow-Origin": "https://gayathiri120799.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) return reply({ error: "Sign-in required" }, 401);

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!url || !anonKey) return reply({ error: "Backend configuration incomplete" }, 500);

  const authClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });
  const { data, error } = await authClient.auth.getUser();
  if (error || !data.user) return reply({ error: "Invalid or expired session" }, 401);

  // No Aadhaar number or OTP is accepted or logged by this placeholder.
  // Implement provider-specific request/verify operations only after approval,
  // using the provider's documented API and server-side secrets.
  return reply({
    enabled: false,
    status: "provider_onboarding_required",
    message: "Aadhaar OTP is unavailable until an authorised UIDAI AUA/Sub-AUA provider is onboarded and its approved API is configured.",
  }, 503);
});
