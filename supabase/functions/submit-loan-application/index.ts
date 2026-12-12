// Bank Bridge India - prototype application endpoint.
// Requires a signed-in Supabase user. Never put the service-role key in the browser.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: cors });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) return reply({ error: "Sign-in required" }, 401);

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceKey) return reply({ error: "Backend configuration incomplete" }, 500);

  const authClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });
  const { data: userData, error: userError } = await authClient.auth.getUser();
  if (userError || !userData.user) return reply({ error: "Invalid or expired session" }, 401);
  const user = userData.user;

  let input: Record<string, unknown>;
  try { input = await req.json(); } catch { return reply({ error: "Invalid JSON" }, 400); }

  const applicant_name = String(input.applicant_name ?? "").trim();
  const mobile = String(input.mobile ?? "").replace(/\D/g, "");
  const email = input.email ? String(input.email).trim() : null;
  const amount = Number(input.loan_amount);
  const tenure = Number(input.tenure_months);
  const consent = input.consent_given === true;
  const date_of_birth = input.date_of_birth ? String(input.date_of_birth) : null;
  const selected_bank_name = input.selected_bank_name ? String(input.selected_bank_name).slice(0, 160) : null;
  const loan_type = input.loan_type ? String(input.loan_type).slice(0, 60) : null;
  const applicant_state = input.state ? String(input.state).slice(0, 100) : null;
  const applicant_district = input.district ? String(input.district).slice(0, 100) : null;
  const bank_id = input.bank_id ? String(input.bank_id) : null;
  const loan_product_id = input.loan_product_id ? String(input.loan_product_id) : null;

  if (applicant_name.length < 2 || applicant_name.length > 120) return reply({ error: "Enter a valid applicant name" }, 400);
  if (!/^\d{10}$/.test(mobile)) return reply({ error: "Enter a valid 10-digit Indian mobile number" }, 400);
  const authenticatedMobile = String(user.phone ?? "").replace(/\D/g, "").slice(-10);
  if (!authenticatedMobile || authenticatedMobile !== mobile) return reply({ error: "Application mobile number must match the verified Supabase phone number" }, 403);
  if (!date_of_birth || !/^\d{4}-\d{2}-\d{2}$/.test(date_of_birth)) return reply({ error: "A valid date of birth is required" }, 400);
  const birth = new Date(`${date_of_birth}T00:00:00Z`);
  if (Number.isNaN(birth.getTime()) || birth.toISOString().slice(0,10) !== date_of_birth) return reply({ error: "Invalid date of birth" }, 400);
  const now = new Date();
  let age = now.getUTCFullYear() - birth.getUTCFullYear();
  if (now.getUTCMonth() < birth.getUTCMonth() || (now.getUTCMonth() === birth.getUTCMonth() && now.getUTCDate() < birth.getUTCDate())) age--;
  if (age < 18) return reply({ error: "Applicants must be at least 18 years old" }, 403);
  if (!Number.isFinite(amount) || amount <= 0 || amount > 100000000) return reply({ error: "Invalid loan amount" }, 400);
  if (!Number.isInteger(tenure) || tenure < 1 || tenure > 600) return reply({ error: "Invalid tenure in months" }, 400);
  if (!consent) return reply({ error: "Applicant consent is required" }, 400);

  // Confirm any selected bank/product is active. URLs are never accepted from the browser.
  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  // Require a server-recorded successful Aadhaar authentication from an authorised
  // provider. A browser flag or client-supplied verification status is never trusted.
  const { data: aadhaarVerification, error: aadhaarError } = await admin
    .from("aadhaar_verifications")
    .select("status, verified_at")
    .eq("user_id", user.id)
    .eq("status", "verified")
    .not("verified_at", "is", null)
    .maybeSingle();
  if (aadhaarError) return reply({ error: "Aadhaar verification status could not be checked. Apply the Aadhaar database migration first." }, 503);
  if (!aadhaarVerification) return reply({ error: "Successful Aadhaar authentication through an authorised provider is required before loan submission." }, 403);

  let bank: { loan_application_url: string | null; name: string } | null = null;
  if (bank_id) {
    const { data, error } = await admin.from("banks").select("id,name,loan_application_url")
      .eq("id", bank_id).eq("active", true).maybeSingle();
    if (error || !data) return reply({ error: "Selected bank is unavailable" }, 400);
    bank = data;
  }
  if (loan_product_id) {
    const { data, error } = await admin.from("loan_products").select("id,bank_id")
      .eq("id", loan_product_id).eq("active", true).maybeSingle();
    if (error || !data || (bank_id && data.bank_id !== bank_id)) return reply({ error: "Selected loan product is unavailable" }, 400);
  }

  const record = {
    user_id: user.id,
    bank_id,
    loan_product_id,
    selected_bank_name,
    loan_type,
    applicant_state,
    applicant_district,
    applicant_name,
    mobile,
    email,
    date_of_birth,
    occupation: input.occupation ? String(input.occupation).slice(0, 80) : null,
    loan_amount: amount,
    tenure_months: tenure,
    loan_purpose: input.loan_purpose ? String(input.loan_purpose).slice(0, 500) : null,
    address: input.address ? String(input.address).slice(0, 1000) : null,
    consent_given: true,
    verification_status: "verified_by_partner",
    status: "submitted",
  };

  const { data: application, error } = await admin.from("loan_applications")
    .insert(record).select("id,status,created_at").single();
  if (error) return reply({ error: "Could not save application", detail: error.message }, 500);

  await admin.from("application_status_history").insert({
    application_id: application.id, user_id: user.id, old_status: null, new_status: "submitted",
  });

  // Redirect is selected from the trusted bank catalogue, never from user-supplied input.
  return reply({
    application,
    bank_name: bank?.name ?? selected_bank_name,
    selected_bank_name,
    redirect_url: bank?.loan_application_url ?? null,
    message: "Prototype application saved. The bank must make the final decision.",
  }, 201);
});
