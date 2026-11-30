// The StoreKit chain and OCSP responses contain DER (RFC 5280 and RFC 6960).
// Node's native X509/crypto operations verify every signature. Keep DER views
// bounded to the parent TLV and retain the exact signed bytes.
import { X509Certificate, createHash, verify as signature } from "node:crypto";
import root from "./apple-root.json" with {type:"json"};
import { check, Failure } from "./identity.mjs";

function valid(value) { check(value, 400, "invalid-apple-certificate"); }
function node(bytes, offset=0, limit=bytes.length) {
  const start=offset, tag=bytes[offset++]; let len=bytes[offset++];
  valid(offset<=limit && (tag&31)!==31);
  if(len>=128) {
    const count=len&127;
    valid(count>0 && count<=3 && offset+count<=limit && bytes[offset]!==0);
    len=0; for(let i=0;i<count;i++) len=len*256+bytes[offset++];
    valid(len>=128);
  }
  valid(offset+len<=limit);
  return {tag,raw:bytes.subarray(start,offset+len),value:bytes.subarray(offset,offset+len)};
}
function parts(n) {
  const rows=[];
  for(let pos=0;pos<n.value.length;) { const x=node(n.value,pos); rows.push(x);pos+=x.raw.length; }
  return rows;
}
function at(n,tag) { valid(n?.tag===tag); return n; }
function der(tag, bytes) {
  const len=bytes.length;
  const header=len<128?[tag,len]:len<256?[tag,129,len]:[tag,130,len>>8,len&255];
  return Buffer.concat([Buffer.from(header),bytes]);
}
const seq=(...args)=>der(48,Buffer.concat(args));
const hash=(alg,bytes)=>createHash(alg).update(bytes).digest();
const parsed = new WeakMap();
function certParts(cert) {
  if (parsed.has(cert)) return parsed.get(cert);
  const tbs=parts(parts(node(cert.raw))[0]);
  const off=tbs[0].tag===160?1:0;
  const spki=parts(at(tbs[off+5],48));const key=at(spki[1],3).value;
  valid(key[0]===0);
  const fields={serial:at(tbs[off],2).raw,subject:at(tbs[off+4],48),key:key.subarray(1),extensions:tbs.find(x=>x.tag===163)};
  parsed.set(cert,fields);
  return fields;
}
function extension(p,oid) {
  if(!p.extensions)return undefined;
  for(const ext of parts(parts(p.extensions)[0])) {
    const values=parts(ext);
    if(at(values[0],6).value.toString("hex")===oid)return at(values.at(-1),4).value;
  }
}
const lifetime = new WeakMap();
function dates(cert,now) {
  let times=lifetime.get(cert);
  if (!times) {
    times=[Date.parse(cert.validFrom),Date.parse(cert.validTo)];
    lifetime.set(cert,times);
  }
  valid(times[0]<=now && now<=times[1]);
  return times[1];
}
function timestamp(n) {
  const text=at(n,24).value.toString("ascii");
  valid(/^\d{14}Z$/.test(text));
  const iso=text.replace(/^(\d{4})(\d\d)(\d\d)(\d\d)(\d\d)(\d\d)Z$/,"$1-$2-$3T$4:$5:$6Z");
  const t=Date.parse(iso); valid(Number.isFinite(t));return t;
}
const ECDSA = {"2a8648ce3d040302":"sha256","2a8648ce3d040303":"sha384","2a8648ce3d040304":"sha512"};
const RSA = {"2a864886f70d01010b":"sha256","2a864886f70d01010c":"sha384","2a864886f70d01010d":"sha512"};
const sha256Alg=Buffer.from("300d06096086480165030402010500","hex");
function certID(subject,issuer) {
  return seq(sha256Alg,der(4,hash("sha256",issuer.subject.raw)),der(4,hash("sha256",issuer.key)),subject.serial);
}
function responderMatches(id,p) {
  if(id.tag===162)return at(parts(id)[0],4).value.equals(hash("sha1",p.key)); // RFC 6960 key identifier only.
  if(id.tag===161)return at(parts(id)[0],48).raw.equals(p.subject.raw);
  return false;
}
function inspectOCSP(buffer, id, authority, now) {
  const top=node(buffer);valid(top.raw.length===buffer.length);
  const [status,response]=parts(at(top,48));valid(at(status,10).value.equals(Buffer.from([0])));
  const [type,octets]=parts(at(parts(at(response,160))[0],48));
  valid(at(type,6).value.toString("hex")==="2b0601050507300101");
  const [info,algorithm,bits,embedded]=parts(at(node(at(octets,4).value),48));
  const rows=parts(at(info,48));const offset=rows[0].tag===160?1:0;
  const responder=rows[offset]; const produced=timestamp(rows[offset+1]);
  valid(produced<=now+60000);
  let signer=responderMatches(responder,certParts(authority)) ? authority : null;
  if(!signer && embedded) {
    const certRows=parts(at(parts(at(embedded,160))[0],48));valid(certRows.length<=6);
    for(const c of certRows) {
      const candidate=new X509Certificate(at(c,48).raw);
      if(responderMatches(responder,certParts(candidate))) { signer=candidate;break; }
    }
  }
  valid(signer);const signerExpiry=dates(signer,now);
  if(signer!==authority) {
    valid(signer.checkIssued(authority) && signer.verify(authority.publicKey));
    const eku=extension(certParts(signer),"551d25");
    valid(eku && parts(at(node(eku),48)).some(x=>at(x,6).value.toString("hex")==="2b06010505070309"));
  }
  const alg=at(parts(at(algorithm,48))[0],6).value.toString("hex");
  const digest=signer.publicKey.asymmetricKeyType==="ec" ? ECDSA[alg] : signer.publicKey.asymmetricKeyType==="rsa" ? RSA[alg] : null;
  valid(digest && at(bits,3).value[0]===0 && signature(digest,info.raw,signer.publicKey,bits.value.subarray(1)));
  const requested=parts(node(id));
  for(const item of parts(at(rows[offset+2],48))) {
    const [match,condition,thisUpdate,nextUpdate]=parts(at(item,48));
    const fields=parts(at(match,48));
    if(fields.length!==4 || !parts(fields[0])[0].raw.equals(parts(requested[0])[0].raw) ||
      ![1,2,3].every(i=>fields[i].raw.equals(requested[i].raw)))continue;
    valid(condition.tag===128 && condition.value.length===0);
    const first=timestamp(thisUpdate),end=timestamp(parts(at(nextUpdate,160))[0]);
    valid(first<=now+60000 && first<=end && end>now);
    return Math.min(end,signerExpiry);
  }
  throw new Failure(400,"invalid-apple-certificate");
}
export async function revocation(cert,issuer,now) {
  const id=certID(certParts(cert),certParts(issuer)), req=seq(seq(seq(seq(id))));
  const match=/^OCSP - URI:(https?:\/\/ocsp\.apple\.com\/[A-Za-z0-9_-]+)$/m.exec(cert.infoAccess || "");
  valid(match);
  // RFC 5019 GET permits Apple's OCSP edge to cache a signed response.
  const url=match[1]+"/"+encodeURIComponent(req.toString("base64"));
  let r; try { r=await fetch(url,{redirect:"manual",headers:{Accept:"application/ocsp-response"}}); } catch(error) { const name=String(error.message).toLowerCase(); const reason=["resolve","internal","network","url","connection","denied","unsupported","ssl","tls","timeout"].find(s=>name.includes(s)) || "fetch"; throw new Failure(503,"apple-ocsp-"+reason); }
  check(r.ok,503,"apple-ocsp-http-"+r.status);
  const body=Buffer.from(await r.arrayBuffer());valid(body.length>0 && body.length<=20000);
  try { return inspectOCSP(body,id,issuer,now); } catch(error) { if(error instanceof Failure) throw error; throw new Failure(503,"ocsp-crypto-unavailable"); }
}
const cache=new Map();
const anchor=new X509Certificate(Buffer.from(root.der,"base64"));
async function importLeaf(spki) {
  return crypto.subtle.importKey("spki",spki,{name:"ECDSA",namedCurve:"P-256"},false,["verify"]);
}
function remember(key,publicKey,until) {
  if(cache.size>=16)cache.delete(cache.keys().next().value);
  cache.set(key,{until,publicKey});
  return publicKey;
}
// The leaf and WWDR certificates must prove independent issuer signatures and
// current OCSP status. Only the intermediate leg may terminate at the pinned root.
export async function verifyCertificatePair(role, subject, issuer) {
  valid(role==="leaf" || role==="intermediate");
  valid(role!=="intermediate" || issuer===root.der);
  const now=Date.now();
  const cert=new X509Certificate(Buffer.from(subject,"base64"));
  const authority=issuer===root.der ? anchor : new X509Certificate(Buffer.from(issuer,"base64"));
  const validTo=dates(cert,now), issuerTo=dates(authority,now);
  valid(authority.ca && cert.ca===(role==="intermediate") &&
    cert.checkIssued(authority) && cert.verify(authority.publicKey));
  const oid=role==="leaf" ? "2a864886f76364060b01" : "2a864886f76364060201";
  valid(extension(certParts(cert),oid));
  const result={validTo};
  if (role==="leaf") {
    const key=cert.publicKey;
    valid(key.asymmetricKeyType==="ec" && key.asymmetricKeyDetails?.namedCurve==="prime256v1");
    result.spki=key.export({type:"spki",format:"der"}).toString("base64");
  }
  result.until=Math.min(now+15*60000,validTo,issuerTo,await revocation(cert,authority,now));
  check(result.until>Date.now(),503,"apple-ocsp-expired");
  return result;
}
async function trustedPair(binding, role, subject, issuer, refresh) {
  if (!binding) return verifyCertificatePair(role,subject,issuer);
  const res=await binding.fetch("https://internal/pair", {
    method:"POST",body:JSON.stringify({role,subject,issuer,refresh})
  });
  check(res.ok, res.status===400 ? 400 : 503, res.status===400 ? "invalid-apple-certificate" : "apple-ocsp-unavailable");
  const result=await res.json();
  check(Number.isSafeInteger(result.until) && Number.isSafeInteger(result.validTo) &&
    result.until<=result.validTo && result.until>Date.now() &&
    (role!=="leaf" || typeof result.spki==="string"),503,"apple-ocsp-expired");
  return result;
}
export async function appleSigningKey(chain, db, refresh=false, resolver=null) {
  valid(Array.isArray(chain)&&chain.length===3 && chain.every(x=>typeof x==="string" && x.length<=11000));
  valid(chain[2]===root.der);
  const key=hash("sha256",chain.join(".")).toString("hex"), now=Date.now();
  const old=cache.get(key);
  if(!refresh && old && old.until>now)return old.publicKey;
  if(db && !refresh) {
    const row=await db.prepare("SELECT public_spki,expires_ms FROM verified_chains WHERE digest=?1 AND expires_ms>?2").bind(key,now).first();
    if(row && row.expires_ms>Date.now()) return remember(key,await importLeaf(Buffer.from(row.public_spki,"base64")),row.expires_ms);
  }
  try {
    const [leaf,issuer]=await Promise.all([
      trustedPair(resolver,"leaf",chain[0],chain[1],refresh),
      trustedPair(resolver,"intermediate",chain[1],chain[2],refresh)
    ]);
    const until=Math.min(now+15*60000,leaf.until,issuer.until);
    check(until>Date.now(),503,"apple-ocsp-expired");
    const publicKey=await importLeaf(Buffer.from(leaf.spki,"base64"));
    if(db) await db.batch([
      db.prepare("INSERT INTO apple_certificates VALUES(?1,?2,?3,?4) ON CONFLICT(digest) DO UPDATE SET checked_ms=excluded.checked_ms").bind(key,JSON.stringify(chain),leaf.validTo,now),
      db.prepare("INSERT INTO verified_chains VALUES(?1,?2,?3) ON CONFLICT(digest) DO UPDATE SET public_spki=excluded.public_spki,expires_ms=excluded.expires_ms").bind(key,leaf.spki,until)
    ]);
    return remember(key,publicKey,until);
  } catch(error) { if(error instanceof Failure) throw error; throw new Failure(503,"apple-chain-unavailable"); }
}

// Refresh already validated public certificates before the 15-minute OCSP cache
// expires. The request handler always enforces expiry, even after a failed cron.
export async function refreshCertificates(db,resolver) {
  const now=Date.now();
  await db.batch([db.prepare("DELETE FROM verified_chains WHERE expires_ms<=?1").bind(now),
    db.prepare("DELETE FROM apple_certificates WHERE valid_to<=?1").bind(now)]);
  const rows=await db.prepare("SELECT chain_json FROM apple_certificates WHERE valid_to>?1 AND checked_ms<?2 ORDER BY checked_ms DESC LIMIT 2")
    .bind(now,now-4*60000).all();
  for (const row of rows.results) await appleSigningKey(JSON.parse(row.chain_json),db,true,resolver);
}
