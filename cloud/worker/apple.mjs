import { createHash } from "node:crypto";
import { appleSigningKey } from "./certificates.mjs";
import { ResponseBodyV2DecodedPayloadValidator } from "@apple/app-store-server-library/dist/models/ResponseBodyV2DecodedPayload.js";
import { JWSTransactionDecodedPayloadValidator } from "@apple/app-store-server-library/dist/models/JWSTransactionDecodedPayload.js";
import catalog from "../functions/catalog.json" with {type:"json"};
import { base64url, check, Failure } from "./identity.mjs";

const bundle = "com.gerigonder.arcade";
const appID = 6840165728;
const notifModel = new ResponseBodyV2DecodedPayloadValidator();
const txnModel = new JWSTransactionDecodedPayloadValidator();

const utf8 = new TextEncoder();
let apiAccess;
export async function verifyApple(lane, jws, notification = false, db = null, resolver = null) {
  check(typeof jws === "string" && jws.length < 96000, 400, "invalid-signature");
  let stage="header";
  try {
    const parts=jws.split(".");
    check(parts.length===3 && parts.every(p=>/^[A-Za-z0-9_-]+$/.test(p)),400,"invalid-signature");
    const header=JSON.parse(Buffer.from(parts[0],"base64url").toString());
    check(header.alg==="ES256" && !header.crit,400,"invalid-signature");
    stage="chain";
    const key=await appleSigningKey(header.x5c,db,false,resolver);
    const sig=Buffer.from(parts[2],"base64url");
    stage="signature";
    check(sig.length===64 && await crypto.subtle.verify({name:"ECDSA",hash:"SHA-256"},key,sig,
      Buffer.from(parts[0]+"."+parts[1])),400,"invalid-signature");
    stage="model";
    const payload=JSON.parse(Buffer.from(parts[1],"base64url").toString());
    const expected=lane==="sandbox" ? "Sandbox" : "Production";
    if(notification) {
      check(notifModel.validate(payload) && payload.version==="2.0",400,"invalid-notification");
      const data=payload.data || payload.summary || payload.appData;
      check(data?.bundleId===bundle && data.environment===expected &&
        (lane==="sandbox" || data.appAppleId===appID),400,"different-application");
    } else {
      check(txnModel.validate(payload) && payload.bundleId===bundle &&
        payload.environment===expected,400,"different-application");
    }
    return payload;
  } catch(error) {
    if(error instanceof Failure)throw error;
    throw new Failure(503,"apple-"+stage+"-unavailable");
  }
}
async function access(env) {
  const now = Math.floor(Date.now()/1000);
  if (apiAccess && apiAccess.exp > now+30) return apiAccess.jwt;
  const json = x => base64url(utf8.encode(JSON.stringify(x)));
  const message = json({alg:"ES256",kid:env.APPLE_KEY_ID,typ:"JWT"})+"."+
    json({iss:env.APPLE_ISSUER_ID,iat:now,exp:now+240,aud:"appstoreconnect-v1",bid:bundle});
  const der = Buffer.from(env.APPLE_IAP_KEY.replace(/-----[^-]+-----|\s/g,""),"base64");
  const key = await crypto.subtle.importKey("pkcs8",der,{name:"ECDSA",namedCurve:"P-256"},false,["sign"]);
  const sig = await crypto.subtle.sign({name:"ECDSA",hash:"SHA-256"},key,utf8.encode(message));
  apiAccess = {jwt:message+"."+base64url(sig),exp:now+240};
  return apiAccess.jwt;
}
const readiness = new Map();
let capability;
export function checkoutCredential(env,lane) {
  if ((lane==="sandbox" ? env.SANDBOX_CHECKOUT : env.PRODUCTION_CHECKOUT)!=="open") return "";
  if (!capability || capability.source!==env.APPLE_IAP_KEY) {
    capability={source:env.APPLE_IAP_KEY, fingerprint:createHash("sha256").update(env.APPLE_IAP_KEY).digest("hex")};
  }
  return env.APPLE_ISSUER_ID+"/"+env.APPLE_KEY_ID+"/"+capability.fingerprint;
}
export async function checkoutReady(env, lane, knownExpiry) {
  const id=checkoutCredential(env,lane);
  if (!id) return false;
  const cacheKey=lane+"/"+id;
  const db=lane==="sandbox" ? env.SANDBOX : env.PRODUCTION;
  const cache=readiness.get(cacheKey), now=Date.now();
  if (cache && cache.until>now) return cache.ready;
  const host=lane==="sandbox" ? "api.storekit-sandbox.apple.com" : "api.storekit.apple.com";
  let ready=false;
  try {
    // Only the Apple API probe writes this short-lived status. No wallet or user data is cached.
    const expires=knownExpiry ?? (await db.prepare("SELECT expires_ms FROM store_readiness WHERE credential=?1 AND expires_ms>?2")
      .bind(id,now).first())?.expires_ms;
    if (expires>now && expires<=now+300000) {
      readiness.set(cacheKey,{ready:true,until:expires});
      return true;
    }
    // Probe the store credential before opening the payment sheet. Never grant from history.
    const answer=await fetch("https://"+host+"/inApps/v1/notifications/history",{
      method:"POST",redirect:"manual",headers:{Authorization:"Bearer "+await access(env),"Content-Type":"application/json"},
      body:JSON.stringify({startDate:now-65000,endDate:now-5000,notificationType:"TEST"})});
    ready=answer.ok && Array.isArray((await answer.json()).notificationHistory);
    if (ready) {
      try {
        await db.prepare("INSERT INTO store_readiness(credential,expires_ms) VALUES(?1,?2) ON CONFLICT(credential) DO UPDATE SET expires_ms=excluded.expires_ms")
          .bind(id,now+300000).run();
      } catch { /* The current request has already authenticated with Apple. */ }
    }
  } catch { ready=false; }
  readiness.set(cacheKey,{ready,until:now+(ready?300000:30000)});
  return ready;
}
export async function currentTransaction(env, lane, submitted) {
  check(typeof submitted.transactionId === "string" && /^\d{1,32}$/.test(submitted.transactionId),400,"invalid-transaction");
  const host = lane === "sandbox" ? "api.storekit-sandbox.apple.com" : "api.storekit.apple.com";
  const res = await fetch("https://"+host+"/inApps/v1/transactions/"+submitted.transactionId,
    {headers:{Authorization:"Bearer "+await access(env)},redirect:"manual"});
  check(res.ok, 503, "apple-lookup-unavailable");
  const tx = await verifyApple(lane, (await res.json()).signedTransactionInfo,false,lane==="sandbox" ? env.SANDBOX : env.PRODUCTION,env.APPLE_OCSP);
  const sku = Object.hasOwn(catalog.products,tx.productId) && catalog.products[tx.productId];
  check(tx.transactionId === submitted.transactionId && tx.productId === submitted.productId && sku &&
    tx.type === (sku.kind === "permanent" ? "Non-Consumable" : "Consumable") &&
    Number.isInteger(tx.quantity) && tx.quantity >= 1 && tx.quantity <= 10 && (sku.kind!=="permanent" || tx.quantity===1) && Number.isSafeInteger(tx.signedDate),
    400, "invalid-product");
  const percentage = tx.revocationPercentage ?? 100000;
  check(!tx.revocationDate || (Number.isInteger(percentage) && percentage >= 0 && percentage <= 100000),
    503, "unsupported-refund");
  const remaining = tx.revocationDate ? 100000-percentage : 100000;
  return {id:tx.transactionId, token:(tx.appAccountToken || "").toLowerCase(), product:tx.productId,
    quantity:tx.quantity, active:remaining > 0 ? tx.quantity : 0,
    credits:Math.floor(sku.crystals * tx.quantity * remaining / 100000), signed:tx.signedDate};
}
