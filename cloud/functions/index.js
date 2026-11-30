"use strict";
const {onRequest} = require("firebase-functions/v2/https");
const {onMessagePublished} = require("firebase-functions/v2/pubsub");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");
const {apply,purchase,erase,demand,Rejected} = require("./ledger");
const catalog=require("./catalog.json");
const {play,apple,appleTransaction,androidPackage} = require("./stores");
initializeApp();
const db=getFirestore();
const secrets=["APPLE_IAP_SIGNING_KEY","APPLE_IAP_KEY_ID","APPLE_IAP_ISSUER_ID","APPLE_ROOT_CERTS_B64"];
const options={region:"europe-west1",minInstances:0,maxInstances:2,timeoutSeconds:60};
exports.volleyAccount=onRequest({...options,secrets},async(req,res)=>{
  res.set("Cache-Control","no-store");
  if(req.method!=="POST" || !req.is("application/json") || (req.rawBody?.length||0)>64000) return res.sendStatus(400);
  let user;
  try { user=await getAuth().verifyIdToken((req.get("authorization")||"").replace(/^Bearer /,""),true); }
  catch { return res.sendStatus(401); }
  try {
    const op=req.body;
    if(op.kind==="delete") {
      const providers=(await getAuth().getUser(user.uid)).providerData;
      demand((user.firebase.sign_in_provider==="anonymous" && providers.length===0) || Date.now()/1000-user.auth_time<=300,"reauthenticate");
      await erase(db,getAuth(),user.uid);
      return res.json({deleted:true});
    }
    let result;
    if(op.kind==="purchase") {
      const verified=op.platform==="ios" ? await appleTransaction(op.receipt,op.lane) : await play(op.receipt);
      demand(verified.product===op.product,"different-product");
      try { result=await purchase(db,user.uid,verified); }
      catch(error) {
        // Current native store ownership may restore a permanent on a guest device.
        // Never copy the original game wallet or attach a consumed pack to a second UID.
        if(error instanceof Rejected && error.message==="different-account" && catalog.products[verified.product].kind==="permanent"){
          return res.json({deviceOnly:true,lane:verified.lane,product:verified.product,qty:verified.qty});
        }
        throw error;
      }
      return res.json({state:result,lane:verified.lane,product:verified.product,qty:verified.qty});
    }
    result=await apply(db,user.uid,op.lane,op);
    return res.json({state:result,lane:op.lane});
  } catch(error) {
    return res.status(error instanceof Rejected?409:503).json({error:error instanceof Rejected?error.message:"unavailable"});
  }
});
// An older auth-only client can also delete its Firebase identity after cloud rollout.
exports.authAccountDeleted = require("firebase-functions/v1").region("europe-west1")
  .runWith({failurePolicy:true, maxInstances:2}).auth.user()
  .onDelete(user => erase(db,getAuth(),user.uid));

exports.appleStoreNotification=onRequest({...options,secrets},async(req,res)=>{
  if(req.method!=="POST" || typeof req.body?.signedPayload!=="string") return res.sendStatus(400);
  for(const lane of ["production","sandbox"]) {
    let event;
    try { event=await apple(lane).verifier.verifyAndDecodeNotification(req.body.signedPayload); } catch { continue; }
    if(!event.data?.signedTransactionInfo) return res.sendStatus(200);
    try { await purchase(db,null,await appleTransaction(event.data.signedTransactionInfo,lane)); }
    catch(e) { if(!(e instanceof Rejected && ["different-account","account-deleted"].includes(e.message))) return res.sendStatus(503); }
    return res.sendStatus(200);
  }
  return res.sendStatus(400);
});
exports.playStoreNotification=onMessagePublished({...options,topic:"play-billing",retry:true},async event=>{
  const notice=event.data.message.json;
  if(notice.packageName!==androidPackage) return;
  const token=notice.oneTimeProductNotification?.purchaseToken || notice.voidedPurchaseNotification?.purchaseToken;
  if(!token) return;
  try { await purchase(db,null,await play(token)); }
  catch(e){ if(!(e instanceof Rejected && ["different-account","account-deleted","pending-or-unverified"].includes(e.message))) throw new Error("store-reconciliation-pending"); }
});
