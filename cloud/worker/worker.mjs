import { refreshCertificates } from "./certificates.mjs";
import { identity, accountToken, check, Failure } from "./identity.mjs";
import { verifyApple, currentTransaction, checkoutReady, checkoutCredential } from "./apple.mjs";
import { state, readWallet, record, spend, close } from "./ledger.mjs";
const response = (value,status=200) => Response.json(value,{status,headers:{"cache-control":"no-store"}});
async function jsonBody(request) {
  check((request.headers.get("content-type") || "").split(";")[0].trim()==="application/json",415,"json-required");
  // The runtime sets Content-Length for fixed-length bodies. Chunked bodies
  // still use the streaming size limit. Check actual length on both paths.
  const declared=request.headers.get("content-length");
  if (declared !== null) {
    check(/^\d+$/.test(declared) && Number(declared)<=100000,413,"body-too-large");
  }
  const reader = request.body?.getReader(); check(reader,400,"missing-body");
  const chunks=[]; let size=0;
  for (;;) {
    const {done,value}=await reader.read(); if(done) break;
    size+=value.length; if(size>100000) { await reader.cancel(); throw new Failure(413,"body-too-large"); }
    chunks.push(value);
  }
  try { const body=JSON.parse(new TextDecoder().decode(chunks.length===1 ? chunks[0] : Buffer.concat(chunks))); check(body && !Array.isArray(body) && typeof body==="object",400,"invalid-json"); return body; }
  catch { throw new Failure(400,"invalid-json"); }
}
async function handle(request, env) {
  const path=new URL(request.url).pathname;
  if(path==="/health" && request.method==="GET") return response({service:"volleywake-store",version:2});
  check(request.method==="POST",405,"post-required");
  const match = /^\/apple\/notifications\/(sandbox|production)$/.exec(path);
  if(match) {
    const lane=match[1], db=lane==="sandbox" ? env.SANDBOX : env.PRODUCTION;
    const body=await jsonBody(request);
    const note=await verifyApple(lane,body.signedPayload,true,db,env.APPLE_OCSP);
    check(typeof note.notificationUUID==="string",400,"invalid-notification");
    if(["REFUND","REFUND_REVERSED","REVOKE","ONE_TIME_CHARGE"].includes(note.notificationType))
      check(note.data?.signedTransactionInfo,400,"missing-signed-transaction");
    if(note.data?.signedTransactionInfo) {
      const submitted=await verifyApple(lane,note.data.signedTransactionInfo,false,db,env.APPLE_OCSP);
      const tx=await currentTransaction(env,lane,submitted);
      if(tx.token) await record(db,tx);
    }
    return response({accepted:true});
  }
  check(path==="/v1/store",404,"unknown-route");
  const claims=await identity(request), token=await accountToken(env.ACCOUNT_TOKEN_KEY,claims.sub);
  const op=await jsonBody(request);
  check(op.lane==="production" || op.lane==="sandbox",400,"invalid-environment");
  const db=op.lane==="sandbox" ? env.SANDBOX : env.PRODUCTION;
  if(op.kind==="delete") {
    check(claims.auth_time>=Date.now()/1000-600 || (claims.firebase?.sign_in_provider==="anonymous" && claims.iat>=Date.now()/1000-120),403,"reauthenticate");
    // Both tombstones are retryable. Native Auth deletion follows both confirmations.
    await Promise.all([close(env.SANDBOX,token),close(env.PRODUCTION,token)]);
    return response({deleted:true});
  }
  check(["sync","purchase","spend"].includes(op.kind),400,"unknown-operation");
  if(op.kind==="sync") {
    const wallet=await readWallet(db,token,checkoutCredential(env,op.lane));
    return response({lane:op.lane,appAccountToken:token,checkoutAllowed:await checkoutReady(env,op.lane,wallet.readyUntil),state:wallet.state});
  }
  const opened=await db.batch([db.prepare("INSERT INTO accounts(token) VALUES(?1) ON CONFLICT DO NOTHING").bind(token),
    db.prepare("SELECT closed FROM accounts WHERE token=?1").bind(token)]);
  check(opened[1].results[0]?.closed===0,409,"account-deleted");
  let row;
  if(op.kind==="purchase") {
    check(op.platform==="ios",400,"unsupported-platform");
    const submitted=await verifyApple(op.lane,op.receipt,false,db,env.APPLE_OCSP);
    const tx=await currentTransaction(env,op.lane,submitted);
    check(tx.token===token,409,"different-account");
    check(tx.product===op.product && tx.quantity===op.quantity,400,"invalid-product");
    const prefix=op.lane==="production" ? "ios:" : "ios:sandbox:";
    const digest=Buffer.from(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(prefix+tx.id))).toString("hex");
    check(digest===op.digest,400,"invalid-transaction");
    row=await record(db,tx); check(row,409,"account-deleted");
  } else if(op.kind==="spend") { await spend(db,token,op.id,op.item); }
  return response({lane:op.lane,appAccountToken:token,checkoutAllowed:await checkoutReady(env,op.lane),state:await state(db,token),
    ...(row ? {qty:row.active,product:row.product,digest:op.digest} : {})});
}
export default {async scheduled(_event,env) {
  await Promise.all([refreshCertificates(env.SANDBOX,env.APPLE_OCSP),refreshCertificates(env.PRODUCTION,env.APPLE_OCSP)]);
}, async fetch(request,env) {
  try { return await handle(request,env); }
  catch(error) { return response({error:error instanceof Failure ? error.message : "temporarily-unavailable"},error instanceof Failure ? error.status : 503); }
}};
