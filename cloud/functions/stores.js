"use strict";
const {GoogleAuth} = require("google-auth-library");
const {AppStoreServerAPIClient, Environment, SignedDataVerifier} = require("@apple/app-store-server-library");
const {demand} = require("./ledger");
const catalog = require("./catalog.json");
const google = new GoogleAuth({scopes:["https://www.googleapis.com/auth/androidpublisher"]});
const androidPackage = "com.gerigonder.arcade";
async function play(token) {
  demand(typeof token==="string" && token.length>10 && token.length<4096,"invalid-token");
  const client=await google.getClient();
  const {data} = await client.request({url:
    "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"+androidPackage+"/purchases/productsv2/tokens/"+encodeURIComponent(token)});
  const state=data.purchaseStateContext?.purchaseState;
  demand(state==="PURCHASED" || state==="CANCELLED","pending-or-unverified");
  demand(data.productLineItem?.length===1,"unknown-line-item");
  const item=data.productLineItem[0], details=item.productOfferDetails || {};
  demand(Object.hasOwn(catalog.products,item.productId),"unknown-sku");
  return {platform:"android",lane:data.testPurchaseContext?"sandbox":"production",id:token,product:item.productId,
    qty:state==="CANCELLED"?0:Number(details.refundableQuantity ?? details.quantity ?? 1)};
}
function apple(lane) {
  demand(lane==="sandbox" || lane==="production","invalid-environment");
  const env = lane==="sandbox" ? Environment.SANDBOX : Environment.PRODUCTION;
  const roots = JSON.parse(process.env.APPLE_ROOT_CERTS_B64).map(s=>Buffer.from(s,"base64"));
  const bundle = process.env.APPLE_BUNDLE_ID;
  return {verifier:new SignedDataVerifier(roots,true,env,bundle,Number(process.env.APPLE_APP_ID)),
    api:new AppStoreServerAPIClient(process.env.APPLE_IAP_SIGNING_KEY,process.env.APPLE_IAP_KEY_ID,process.env.APPLE_IAP_ISSUER_ID,bundle,env)};
}
async function appleTransaction(jws,lane) {
  demand(typeof jws==="string" && jws.length<36000,"invalid-receipt");
  const {verifier,api}=apple(lane);
  const submitted=await verifier.verifyAndDecodeTransaction(jws);
  const latest=await api.getTransactionInfo(submitted.transactionId);
  const tx=await verifier.verifyAndDecodeTransaction(latest.signedTransactionInfo);
  const sku=catalog.products[tx.productId];
  demand(tx.transactionId===submitted.transactionId && sku &&
    tx.type===(sku.kind==="permanent"?"Non-Consumable":"Consumable"),"unknown-sku");
  return {platform:"ios",lane,id:tx.transactionId,product:tx.productId,qty:tx.revocationDate?0:tx.quantity};
}
module.exports={play,apple,appleTransaction,androidPackage};
