const enc = new TextEncoder();
const audience = "volleywake";
const keysURL = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";
let googleKeys;
const sessions=new Map();
let hmacKey;

export class Failure extends Error {
  constructor(status, code) { super(code); this.status = status; }
}
export function check(condition, status, code) {
  if (!condition) throw new Failure(status, code);
}
export function decode64(text) {
  return Uint8Array.from(atob(text.replace(/-/g, "+").replace(/_/g, "/")), c => c.charCodeAt(0));
}
export function base64url(bytes) {
  return btoa(String.fromCharCode(...new Uint8Array(bytes))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
export async function identity(request) {
  const bearer = (request.headers.get("authorization") || "").match(/^Bearer ([A-Za-z0-9._-]{40,8192})$/);
  check(bearer, 401, "authentication-required");
  const now = Math.floor(Date.now()/1000);
  const fingerprint=base64url(await crypto.subtle.digest("SHA-256",enc.encode(bearer[1])));
  const hit=sessions.get(fingerprint);
  if(hit && hit.until>now) return hit.claims;
  const parts = bearer[1].split(".");
  check(parts.length === 3, 401, "invalid-token");
  let header, claims, signature;
  try {
    const json = s => JSON.parse(new TextDecoder().decode(decode64(s)));
    header = json(parts[0]); claims = json(parts[1]); signature = decode64(parts[2]);
  } catch { throw new Failure(401, "invalid-token"); }
  check(header?.alg === "RS256" && typeof header.kid === "string" &&
    claims?.aud === audience && claims.iss === "https://securetoken.google.com/"+audience &&
    typeof claims.sub === "string" && claims.sub.length > 0 && claims.sub.length <= 128 &&
    Number.isInteger(claims.exp) && claims.exp > now && Number.isInteger(claims.iat) &&
    claims.iat <= now+30 && Number.isInteger(claims.auth_time) && claims.auth_time <= claims.iat+30, 401, "invalid-token");
  if (!googleKeys || googleKeys.until <= now) {
    const res = await fetch(keysURL);
    check(res.ok, 503, "identity-keys-unavailable");
    const keys = (await res.json()).keys;
    const ttl = Number((res.headers.get("cache-control") || "").match(/max-age=(\d+)/)?.[1] || 60);
    googleKeys = { keys, imports:new Map(), until: now + Math.min(ttl, 21600) };
  }
  const jwk = googleKeys.keys.find(k => k.kid === header.kid && k.kty === "RSA" && k.alg === "RS256");
  check(jwk, 401, "unknown-signing-key");
  let key=googleKeys.imports.get(jwk.kid);
  if(!key) {
    key=await crypto.subtle.importKey("jwk",jwk,{name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"},false,["verify"]);
    googleKeys.imports.set(jwk.kid,key);
  }
  check(await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, signature, enc.encode(parts[0]+"."+parts[1])), 401, "invalid-token");
  if(sessions.size>=64) sessions.delete(sessions.keys().next().value);
  sessions.set(fingerprint,{claims,until:Math.min(now+60,claims.exp,googleKeys.until)});
  return claims;
}
export async function accountToken(secret, uid) {
  if(!hmacKey || hmacKey.source!==secret) {
    hmacKey={source:secret,key:await crypto.subtle.importKey("raw",decode64(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"])};
  }
  const key=hmacKey.key;
  const bytes = new Uint8Array(await crypto.subtle.sign("HMAC", key, enc.encode("volleywake/storekit/v1/"+uid))).slice(0,16);
  bytes[6] = (bytes[6] & 15) | 0x80; bytes[8] = (bytes[8] & 63) | 128;
  const hex = Array.from(bytes, b=>b.toString(16).padStart(2,"0")).join("");
  return [hex.slice(0,8),hex.slice(8,12),hex.slice(12,16),hex.slice(16,20),hex.slice(20)].join("-");
}
