// Bank Bridge India — UIDAI Paperless Offline e-KYC verification.
// This performs offline document verification only. It does NOT call the UIDAI
// Aadhaar authentication/OTP API. The separate phone OTP is handled by Supabase Auth.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { ZipReader, BlobReader, TextWriter } from "npm:@zip.js/zip.js@2.7.57";
import { DOMParser } from "npm:@xmldom/xmldom@0.8.10";
import { SignedXml } from "npm:xml-crypto@6.1.2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://gayathiri120799.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });

async function sha256Hex(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}

function oneElement(parent: Document | Element, localName: string): Element | null {
  const list = parent.getElementsByTagName(localName);
  return list.length ? list.item(0) as Element : null;
}

async function authenticatedUser(req: Request) {
  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) throw new Error("A verified mobile OTP session is required.");
  const url = Deno.env.get("SUPABASE_URL");
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anon || !service) throw new Error("Supabase Edge Function secrets are incomplete.");
  const authClient = createClient(url, anon, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  });
  const { data, error } = await authClient.auth.getUser();
  if (error || !data.user) throw new Error("Your mobile OTP session is invalid or expired.");
  const admin = createClient(url, service, { auth: { persistSession: false } });
  return { user: data.user, admin };
}

function parseXml(xml: string): Document {
  const errors: string[] = [];
  const parser = new DOMParser({
    errorHandler: {
      warning: (message: string) => errors.push(message),
      error: (message: string) => errors.push(message),
      fatalError: (message: string) => errors.push(message),
    },
  });
  const doc = parser.parseFromString(xml, "application/xml");
  if (errors.length || !doc.documentElement || doc.getElementsByTagName("parsererror").length) {
    throw new Error("The uploaded XML is malformed or cannot be parsed.");
  }
  return doc;
}

async function verifyUidaiSignature(xml: string, doc: Document): Promise<void> {
  const trustedCert = Deno.env.get("UIDAI_OFFLINE_CERT_PEM");
  if (!trustedCert || !trustedCert.includes("BEGIN CERTIFICATE")) {
    throw new Error("The current UIDAI offline-verification signing certificate has not been configured in Supabase secrets.");
  }
  const dsigNs = "http://www.w3.org/2000/09/xmldsig#";
  const root = doc.documentElement;
  const signatures = root.getElementsByTagNameNS(dsigNs, "Signature");
  if (signatures.length !== 1) throw new Error("The XML must contain exactly one UIDAI XML digital signature.");
  const signatureNode = signatures.item(0) as Element;
  if (signatureNode.parentNode !== root) throw new Error("The XML signature is not attached to the expected UIDAI document root.");

  const signedInfo = oneElement(signatureNode, "SignedInfo");
  const signatureMethod = signedInfo?.getElementsByTagNameNS(dsigNs, "SignatureMethod").item(0) as Element | null;
  const canonicalization = signedInfo?.getElementsByTagNameNS(dsigNs, "CanonicalizationMethod").item(0) as Element | null;
  const references = signedInfo?.getElementsByTagNameNS(dsigNs, "Reference");
  const digestMethod = references?.length ? (references.item(0) as Element).getElementsByTagNameNS(dsigNs, "DigestMethod").item(0) as Element | null : null;
  if (!signedInfo || !signatureMethod || !canonicalization || !references || references.length !== 1) {
    throw new Error("The XML signature structure is not a supported UIDAI Offline e-KYC signature.");
  }
  if (signatureMethod.getAttribute("Algorithm") !== "http://www.w3.org/2000/09/xmldsig#rsa-sha1" ||
      canonicalization.getAttribute("Algorithm") !== "http://www.w3.org/TR/2001/REC-xml-c14n-20010315" ||
      (references.item(0) as Element).getAttribute("URI") !== "" ||
      digestMethod?.getAttribute("Algorithm") !== "http://www.w3.org/2001/04/xmlenc#sha256") {
    throw new Error("The XML signature algorithms or signed reference do not match the supported UIDAI format.");
  }

  // Always verify against the trusted certificate configured from UIDAI.
  // Never trust a certificate supplied inside the user-uploaded XML.
  const verifier = new SignedXml({ publicCert: trustedCert, getCertFromKeyInfo: () => trustedCert });
  verifier.loadSignature(signatureNode as unknown as Node);
  const valid = verifier.checkSignature(xml);
  if (!valid) throw new Error("UIDAI digital-signature verification failed. The XML may be altered, invalid or signed with an untrusted certificate.");
  const signedReferences = verifier.getSignedReferences();
  if (!signedReferences || signedReferences.length !== 1) {
    throw new Error("The XML signature did not authenticate the expected document.");
  }
}

async function requireRegisteredOvse() {
  const registrationId = Deno.env.get("UIDAI_OVSE_REGISTRATION_ID");
  if (!registrationId || registrationId.trim().length < 4) {
    throw new Error("UIDAI OVSE registration is not configured. Offline Aadhaar XML verification remains disabled until Bank Bridge India's OVSE registration is approved.");
  }
}

async function checkStatus(req: Request) {
  await requireRegisteredOvse();
  const { user, admin } = await authenticatedUser(req);
  const { data, error } = await admin.from("aadhaar_verifications")
    .select("status,verified_at")
    .eq("user_id", user.id)
    .eq("status", "verified")
    .order("verified_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error) throw new Error("Could not read the server-side verification status.");
  const verified = Boolean(data?.verified_at && Date.now() - new Date(data.verified_at).getTime() < 24 * 60 * 60 * 1000);
  return reply({ verified, status: verified ? "verified" : "not_verified" });
}

async function verifyUpload(req: Request) {
  await requireRegisteredOvse();
  const { user, admin } = await authenticatedUser(req);
  const form = await req.formData();
  const aadhaar = String(form.get("aadhaarNumber") || "").trim();
  const mobile = String(form.get("mobile") || "").trim();
  const shareCode = String(form.get("shareCode") || "");
  const consent = String(form.get("consent") || "") === "true";
  const zipFile = form.get("xmlZip");

  if (!consent) return reply({ verified: false, message: "User consent is required." }, 400);
  if (!/^\d{12}$/.test(aadhaar)) return reply({ verified: false, message: "Enter a valid 12-digit Aadhaar number." }, 400);
  if (!/^\d{10}$/.test(mobile)) return reply({ verified: false, message: "Enter the 10-digit mobile number registered with Aadhaar." }, 400);
  if (!shareCode || shareCode.length > 64) return reply({ verified: false, message: "The UIDAI Share Code is missing or invalid." }, 400);
  if (!(zipFile instanceof File) || !zipFile.name.toLowerCase().endsWith(".zip") || zipFile.size < 1 || zipFile.size > 3 * 1024 * 1024) {
    return reply({ verified: false, message: "Upload the original UIDAI ZIP file (maximum 3 MB)." }, 400);
  }

  const reader = new ZipReader(new BlobReader(zipFile));
  let xml = "";
  try {
    const entries = await reader.getEntries();
    const xmlEntries = entries.filter((entry) => !entry.directory && entry.filename.toLowerCase().endsWith(".xml"));
    if (xmlEntries.length !== 1) throw new Error("The ZIP must contain exactly one XML file.");
    if ((xmlEntries[0].uncompressedSize || 0) > 2 * 1024 * 1024) throw new Error("The extracted XML is too large.");
    xml = await xmlEntries[0].getData(new TextWriter(), { password: shareCode });
  } catch {
    throw new Error("The ZIP could not be opened. Check that you uploaded the original UIDAI ZIP and entered the correct Share Code.");
  } finally {
    await reader.close();
  }

  const doc = parseXml(xml);
  const root = doc.documentElement;
  if (root.localName !== "OfflinePaperlessKyc") throw new Error("This is not a UIDAI Offline Paperless e-KYC XML document.");
  const referenceId = root.getAttribute("referenceId") || root.getAttribute("referenceid") || "";
  if (!/^\d{4}\d{17,}$/.test(referenceId) || referenceId.slice(0, 4) !== aadhaar.slice(-4)) {
    throw new Error("The Aadhaar number does not match the last four digits in the UIDAI Offline XML reference.");
  }

  await verifyUidaiSignature(xml, doc);

  const poi = root.getElementsByTagName("Poi").item(0) as Element | null;
  const xmlMobileHash = poi?.getAttribute("m") || "";
  if (!xmlMobileHash) throw new Error("The UIDAI XML does not contain a registered-mobile hash. Download a fresh Offline XML with mobile sharing enabled.");

  // UIDAI published formula: SHA256(SHA256(mobile + ShareCode)), with the
  // outer SHA-256 operation repeated according to the last Aadhaar digit.
  // UIDAI specifies one repetition when the last digit is 0 or 1.
  const lastDigit = Number(aadhaar.slice(-1));
  const repetitions = lastDigit <= 1 ? 1 : lastDigit;
  let calculated = await sha256Hex(mobile + shareCode);
  for (let i = 0; i < repetitions; i++) calculated = await sha256Hex(calculated);
  if (calculated.toLowerCase() !== xmlMobileHash.toLowerCase()) {
    throw new Error("The mobile number does not match the registered-mobile hash in this UIDAI XML.");
  }

  // Persist only a random verification reference and status. Do not retain Aadhaar,
  // mobile, Share Code, ZIP, XML, name, address, photo or the UIDAI reference ID.
  const { error: deleteError } = await admin.from("aadhaar_verifications").delete().eq("user_id", user.id);
  if (deleteError) throw new Error("Could not update the verification record securely.");
  const { error: insertError } = await admin.from("aadhaar_verifications").insert({
    user_id: user.id,
    provider_reference: "uidai-offline-xml:" + crypto.randomUUID(),
    status: "verified",
    verified_at: new Date().toISOString(),
  });
  if (insertError) throw new Error("The verification succeeded but its secure status could not be saved. Please retry.");

  return reply({ verified: true, status: "verified", message: "UIDAI signature, Aadhaar reference and registered-mobile hash verified." });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return reply({ message: "Method not allowed." }, 405);
  try {
    if ((req.headers.get("content-type") || "").includes("application/json")) {
      const body = await req.json();
      if (body?.action === "status") return await checkStatus(req);
      return reply({ message: "Unsupported request." }, 400);
    }
    return await verifyUpload(req);
  } catch (error) {
    const message = error instanceof Error ? error.message : "Offline verification failed.";
    return reply({ verified: false, status: "failed", message }, 400);
  }
});
