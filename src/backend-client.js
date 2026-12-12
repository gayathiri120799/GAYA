// Bank Bridge India browser-side Supabase adapter (ES module).
// This file is a connection helper; index.html does not import it yet.
// Add your Supabase Project URL and publishable key below before use.
// NEVER place a service-role/secret key in this file.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = "https://xfhkgedunupxzhatjxcq.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_PCrWq4CUXPdX2-RnOzNVFw_F4OJ5CbX";

if (SUPABASE_URL.includes("YOUR_") || SUPABASE_PUBLISHABLE_KEY.includes("YOUR_")) {
  console.warn("Bank Bridge India: configure Supabase URL and publishable key.");
}

export const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);

export async function sendMobileOtp(phone) {
  const normalized = String(phone || "").replace(/\s+/g, "");
  if (!/^\+?[1-9]\d{7,14}$/.test(normalized)) {
    throw new Error("Enter a valid phone number with country code, e.g. +91XXXXXXXXXX.");
  }
  const { error } = await supabase.auth.signInWithOtp({ phone: normalized });
  if (error) throw error;
  return { sent: true };
}

export async function verifyMobileOtp(phone, token) {
  const { data, error } = await supabase.auth.verifyOtp({
    phone: String(phone || "").replace(/\s+/g, ""),
    token: String(token || "").trim(),
    type: "sms",
  });
  if (error) throw error;
  return data;
}

export async function getBanks(category) {
  let query = supabase.from("banks").select(
    "id,name,category,official_website,net_banking_url,loan_application_url,service_states,service_districts"
  ).eq("active", true).order("name");
  if (category) query = query.eq("category", category);
  const { data, error } = await query;
  if (error) throw error;
  return data || [];
}

export async function getLoanProducts(loanType) {
  let query = supabase.from("loan_products")
    .select("id,loan_type,interest_rate,min_amount,max_amount,min_tenure_months,max_tenure_months,rate_source,rate_updated_at,banks(id,name,official_website,loan_application_url)")
    .eq("active", true).order("interest_rate");
  if (loanType) query = query.eq("loan_type", loanType);
  const { data, error } = await query;
  if (error) throw error;
  return data || [];
}

export async function submitLoanApplication(application) {
  const { data: sessionData } = await supabase.auth.getSession();
  const accessToken = sessionData.session?.access_token;
  if (!accessToken) throw new Error("Verify your mobile OTP and sign in before applying.");

  const { data, error } = await supabase.functions.invoke(
    "submit-loan-application",
    { body: application, headers: { Authorization: `Bearer ${accessToken}` } }
  );
  if (error) throw error;
  return data;
}

// Aadhaar verification deliberately remains unavailable in this prototype.
// Connect this only to a contracted, authorized UIDAI ecosystem provider.
export function getAadhaarIntegrationStatus() {
  return {
    enabled: false,
    status: "demo_only",
    message: "No UIDAI connection is configured. Do not enter a real Aadhaar number or OTP.",
  };
}
