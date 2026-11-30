const test = require("node:test");
const assert = require("node:assert/strict");

test("Spark backup rules with two independent Firebase identities", async t => {
  const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;
  assert.equal(process.env.GCLOUD_PROJECT, "demo-volleywake");
  for (const host of [authHost, firestoreHost]) assert.match(host || "", /^127\.0\.0\.1:\d+$/);
  const root = "projects/demo-volleywake/databases/(default)/documents";
  const service = "http://"+firestoreHost+"/v1/"+root;
  async function guest() {
    const r = await fetch("http://"+authHost+"/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator", {
      method:"POST", headers:{"Content-Type":"application/json"}, body:JSON.stringify({returnSecureToken:true})
    });
    assert.equal(r.status, 200);
    return r.json();
  }
  const a = await guest(), b = await guest();
  const path = "/sparkProgress/"+a.localId;
  const fields = {schema:{integerValue:"1"},revision:{integerValue:"1"},stars:{stringValue:"132"},
    gear:{stringValue:"1"+"0".repeat(29)},upgrades:{stringValue:"10200000"}};
  const request = (user, url, method="GET", json) => fetch(service+url, {
    method, headers:{"Content-Type":"application/json", ...(user && {Authorization:"Bearer "+user.idToken})},
    ...(json && {body:JSON.stringify(json)})
  });
  const patch = (user, url, data) => request(user,url,"PATCH",{fields:data});
  await t.test("create and retrieve a bounded career document for the signed-in guest", async () => {
    assert.equal((await request(a,path)).status,404);
    assert.equal((await patch(a,path+"?currentDocument.exists=false",fields)).status,200);
    assert.deepEqual((await (await request(a,path)).json()).fields,fields);
  });
  await t.test("deny listing, cross-account access, unscoped data and all economic fields", async () => {
    for (const user of [null,b]) {
      assert.equal((await request(user,path)).status,403);
      assert.equal((await patch(user,path,fields)).status,403);
    }
    assert.equal((await request(a,"/sparkProgress")).status,403);
    const next = {...fields, revision:{integerValue:"2"}};
    for (const key of ["paid","credits","owned","grants","receipts","commerce","remove_ads"]) {
      assert.equal((await patch(a,path,{...next,[key]:{integerValue:"1"}})).status,403);
    }
    for (const change of [{stars:{stringValue:"04"}},{gear:{stringValue:"x".repeat(30)}},
      {upgrades:{stringValue:"UUUUUUUU"}},{revision:{integerValue:"7"}}]) {
      assert.equal((await patch(a,path,{...next,...change})).status,403);
    }
    for (const target of ["/players/"+a.localId+"/wallets/production","/receipts/"+a.localId]) {
      assert.equal((await request(a,target)).status,403);
      assert.equal((await patch(a,target,fields)).status,403);
    }
  });
  await t.test("two devices cannot replace a newer revision using a stale timestamp", async () => {
    const stamp = (await (await request(a,path)).json()).updateTime;
    const next = {...fields,revision:{integerValue:"2"},stars:{stringValue:"332"}};
    const write = {update:{name:root+path,fields:next},currentDocument:{updateTime:stamp}};
    const commit = () => request(a,":commit","POST",{writes:[write]});
    const replies = await Promise.all([commit(),commit()]);
    assert.equal(replies.filter(r=>r.ok).length,1);
    assert.deepEqual((await (await request(a,path)).json()).fields,next);
  });
  await t.test("deleting progress erases all payload fields and blocks old sessions from rewriting it", async () => {
    const write = {update:{name:root+path,fields:{closed:{booleanValue:true}}},
      updateTransforms:[{fieldPath:"deletedAt",setToServerValue:"REQUEST_TIME"}]};
    assert.equal((await request(b,":commit","POST",{writes:[write]})).status,403);
    assert.equal((await request(a,":commit","POST",{writes:[write]})).status,200);
    const closed = (await (await request(a,path)).json()).fields;
    assert.deepEqual(Object.keys(closed).sort(),["closed","deletedAt"]);
    assert.equal((await patch(a,path,fields)).status,403);
    assert.equal((await request(a,path,"DELETE")).status,403);
  });
});
