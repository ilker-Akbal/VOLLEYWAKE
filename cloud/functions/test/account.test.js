const test = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const express = require("express");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore} = require("firebase-admin/firestore");
const {apply,purchase,hash} = require("../ledger");
const project = "demo-volleywake";
const opid = () => crypto.randomBytes(16).toString("hex");

test("Production handler and transaction ledger against isolated Auth and Firestore emulators", async t => {
  assert.equal(process.env.GCLOUD_PROJECT,project);
  for (const key of ["FIRESTORE_EMULATOR_HOST","FIREBASE_AUTH_EMULATOR_HOST"]) {
    assert.match(process.env[key] || "",/^127\.0\.0\.1:\d+$/);
  }
  const handler = require("../index").volleyAccount;
  const server = express().use(express.json()).post("/",handler).listen(0,"127.0.0.1");
  await new Promise(resolve=>server.once("listening",resolve));
  t.after(()=>new Promise(resolve=>server.close(resolve)));
  const url = "http://127.0.0.1:"+server.address().port;
  const signin = async () => {
    const api="http://"+process.env.FIREBASE_AUTH_EMULATOR_HOST+"/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator";
    const r=await fetch(api,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({returnSecureToken:true})});
    assert.equal(r.status,200);return r.json();
  };
  const a=await signin(), b=await signin();
  const db=getFirestore();
  const post=async(token,op)=> {
    const r=await fetch(url,{method:"POST",headers:{Authorization:"Bearer "+token,"Content-Type":"application/json"},body:JSON.stringify({lane:"production",...op})});
    const body=await r.text();return [r.status,body.startsWith("{")?JSON.parse(body):body];
  };
  const progress={stars:{1:2},gear:["pulse"],upgrades:{core_health:1},tuning:{}};
  await t.test("Real emulator tokens scope every request and rules deny direct cross-account access",async()=>{
    assert.equal((await post("invalid",{kind:"sync",progress}))[0],401);
    assert.equal((await post(a.idToken,{kind:"sync",owner:b.localId,progress,paid:999}))[1].state.paid,0);
    assert.equal((await post(b.idToken,{kind:"sync",progress:{}}))[1].state.stars["1"],undefined);
    const api="http://"+process.env.FIRESTORE_EMULATOR_HOST+"/v1/projects/"+project+"/databases/(default)/documents/players/"+a.localId+"/wallets/production";
    const r=await fetch(api,{headers:{Authorization:"Bearer "+b.idToken}});
    assert.equal(r.status,403);
  });
  await t.test("Link both emulator providers to a guest, recover the same save and reject an existing credential", async () => {
    const guest = await signin();
    const other = await signin();
    assert.equal((await post(guest.idToken, {kind:"sync", progress}))[0], 200);
    let session = guest.idToken;
    for (const provider of ["google.com", "apple.com"]) {
      // The local Authentication emulator accepts a JSON subject for its test identity provider.
      const postBody = new URLSearchParams({providerId:provider, id_token:JSON.stringify({sub:opid()})}).toString();
      const endpoint = "http://" + process.env.FIREBASE_AUTH_EMULATOR_HOST
        + "/identitytoolkit.googleapis.com/v1/accounts:signInWithIdp?key=emulator";
      const authorize = async (currentToken) => {
        const payload = {requestUri:"http://localhost", postBody, returnSecureToken:true};
        if (currentToken) payload.idToken = currentToken;
        const response = await fetch(endpoint, {method:"POST", headers:{"Content-Type":"application/json"},
          body:JSON.stringify(payload)});
        return [response.status, await response.json()];
      };
      const [linkedStatus, linked] = await authorize(session);
      assert.equal(linkedStatus, 200);
      assert.equal(linked.localId, guest.localId);
      session = linked.idToken;
      const [newStatus, newSession] = await authorize();
      assert.equal(newStatus, 200);
      assert.equal(newSession.localId, guest.localId);
      const refreshed = await fetch("http://"+process.env.FIREBASE_AUTH_EMULATOR_HOST+
        "/securetoken.googleapis.com/v1/token?key=emulator", {method:"POST",
        headers:{"Content-Type":"application/x-www-form-urlencoded"},
        body:new URLSearchParams({grant_type:"refresh_token",refresh_token:newSession.refreshToken})});
      assert.equal(refreshed.status,200);
      const renewed = await refreshed.json();
      assert.equal(renewed.user_id,guest.localId);
      const lookup = await fetch(endpoint.replace("signInWithIdp","lookup"),{method:"POST",
        headers:{"Content-Type":"application/json"},body:JSON.stringify({idToken:renewed.id_token})});
      assert.equal(lookup.status,200);
      const account = (await lookup.json()).users[0];
      assert.ok(account.providerUserInfo.some(row=>row.providerId===provider));
      const spark = "http://"+process.env.FIRESTORE_EMULATOR_HOST+
        "/v1/projects/"+project+"/databases/(default)/documents/sparkProgress/";
      const authHeader = {Authorization:"Bearer "+renewed.id_token};
      assert.equal((await fetch(spark+guest.localId,{headers:authHeader})).status,404);
      assert.equal((await fetch(spark+other.localId,{headers:authHeader})).status,403);
      const [syncStatus, recovered] = await post(newSession.idToken, {kind:"sync", progress:{}});
      assert.equal(syncStatus, 200);
      assert.deepEqual(recovered.state.stars, {"1":2});
      const [conflictStatus, conflict] = await authorize(other.idToken);
      assert.equal(conflictStatus, 400);
      assert.equal(conflict.error.message, "FEDERATED_USER_ID_ALREADY_LINKED");
      assert.equal((await post(other.idToken, {kind:"sync", progress:{}}))[1].state.stars["1"], undefined);
    }
    const user = await getAuth().getUser(guest.localId);
    assert.deepEqual(user.providerData.map(p => p.providerId).sort(), ["apple.com", "google.com"]);
  });
  await t.test("Two clients merge progress, deduplicate offline rewards and serialize concurrent spends",async()=>{
    const award={id:opid(),kind:"award",base:32,mode:"campaign",first:false,badges:[]};
    await Promise.all([post(a.idToken,award),post(a.idToken,award)]);
    const spend={kind:"spend",item:"shield_brass",local:0};
    const race=await Promise.all([post(a.idToken,{...spend,id:opid()}),post(a.idToken,{...spend,id:opid()})]);
    assert.ok(race.every(([code,result])=>code===200 && result.state.earned===2));
    const sync=(await post(a.idToken,{kind:"sync",progress:{...progress,stars:{1:1,2:3}}}))[1].state;
    assert.deepEqual(sync.stars,{"1":2,"2":3});assert.equal(sync.earned,2);
    assert.equal((await post(a.idToken,{kind:"spend",id:opid(),item:"trail_dots"}))[0],409);
    assert.equal((await post(a.idToken,{...award,base:31}))[0],409);
  });
  await t.test("Career credits and equipped slots transfer without replaying earnings or double-buying a rank",async()=>{
    const uid=b.localId;
    const initial={weapons:["pulse"],modules:[],selected:{equipment:"sentinel",core:"core_cyan",shield:"shield_arc",trail:"trail_line"}};
    await post(b.idToken,{kind:"sync",progress,layout:initial,layout_revision:0});
    const op={kind:"award",id:opid(),mode:"campaign",base:4,first:false,badges:[],
      battle:{seconds:60,hits:50,kills:50,elites:0,bosses:0,sector:1,level:1,stars:3,collector:0}};
    const s=(await post(b.idToken,op))[1].state;
    assert.equal(s.credits,233);assert.deepEqual(s.layout,initial);
    assert.equal((await post(b.idToken,op))[1].state.credits,233);
    const advance={kind:"advance",id:opid(),action:"rank",rank:1,item:"core_health",local:0};
    const advanced=await apply(db,uid,"production",advance);
    assert.equal(advanced.upgrades.core_health,2);
    assert.ok(advanced.credits<233);
    assert.equal((await apply(db,uid,"production",advance)).credits,advanced.credits);
    await assert.rejects(apply(db,uid,"production",{...advance,id:opid()}),/stale-upgrade/);
  });
  await t.test("Post-verification ledger handles duplicates, partial and late refunds and separates sandbox",async()=>{
    // These are verified-fact fixtures at the accounting seam, never simulated Apple/Google receipts.
    const proof={platform:"android",product:"crystals_100",id:opid(),qty:2,lane:"production"};
    await Promise.all([purchase(db,a.localId,proof),purchase(db,a.localId,proof)]);
    await assert.rejects(purchase(db,b.localId,proof),/different-account/);
    assert.equal((await purchase(db,null,{...proof,qty:1})).paid,100);
    assert.equal((await purchase(db,null,proof)).paid,100);
    const debit={kind:"spend",id:opid(),item:"trail_dots"};
    const state=await apply(db,a.localId,"production",debit);
    assert.equal(state.paid,2);assert.equal(state.earned,0);
    assert.equal((await apply(db,a.localId,"production",debit)).paid,2);
    assert.equal((await purchase(db,null,{...proof,qty:0})).paid,-98);
    assert.equal((await purchase(db,a.localId,{...proof,lane:"sandbox"})).paid,200);
    const perm={platform:"ios",id:opid(),product:"remove_ads",qty:1,lane:"production"};
    assert.equal((await purchase(db,a.localId,perm)).grants.remove_ads,1);
    assert.equal((await purchase(db,null,{...perm,qty:0})).grants.remove_ads,0);
  });
  await t.test("An auth-only client deleting its identity also purges future cloud data", async () => {
    const guest = await signin();
    assert.equal((await post(guest.idToken, {kind:"sync", progress}))[0], 200);
    await getAuth().deleteUser(guest.localId);
    const deleted = require("../index").authAccountDeleted;
    await deleted.run({uid:guest.localId}, {});
    await deleted.run({uid:guest.localId}, {});
    assert.equal((await db.doc("players/"+guest.localId+"/wallets/production").get()).exists, false);
    await assert.rejects(apply(db,guest.localId,"production",{kind:"sync",progress}), /account-deleted/);
  });
  await t.test("Guest deletion purges private data and blocks stale queues",async()=>{
    assert.equal((await post(a.idToken,{kind:"delete"}))[0],200);
    assert.equal((await db.doc("players/"+a.localId+"/wallets/production").get()).exists,false);
    assert.equal((await db.doc("deletedAccounts/"+hash(a.localId)).get()).exists,true);
    await assert.rejects(apply(db,a.localId,"production",{kind:"sync",progress}),/account-deleted/);
    assert.equal((await post(a.idToken,{kind:"sync",progress}))[0],401);
    await assert.rejects(getAuth().getUser(a.localId),/user record/i);
  });
});
