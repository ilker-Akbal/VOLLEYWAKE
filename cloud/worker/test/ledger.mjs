import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
import { record, state, readWallet, spend, close } from "../ledger.mjs";
import { accountToken } from "../identity.mjs";

function database() {
  const sqlite=new DatabaseSync(":memory:");
  sqlite.exec(readFileSync(new URL("../schema.sql",import.meta.url),"utf8"));
  return { prepare(sql){return {bind(...args){return {sql,args,async first(){
      const params=Object.fromEntries(args.map((v,i)=>[String(i+1),v]));
      return sqlite.prepare(sql).get(params) ?? null;
    }};}};},
    async batch(statements) {
      sqlite.exec("BEGIN IMMEDIATE");
      try {
        const rows=statements.map(({sql,args})=>{
          const stmt=sqlite.prepare(sql);
          const params=Object.fromEntries(args.map((v,i)=>[String(i+1),v]));
          if(sql.trimStart().startsWith("SELECT")) return {results:stmt.all(params)};
          return {results:[],meta:{changes:stmt.run(params).changes}};
        });
        sqlite.exec("COMMIT");return rows;
      } catch(e){sqlite.exec("ROLLBACK");throw e;}
    }};
}
const tx=(props={})=>({token:"owner",id:"42",product:"crystals_100",quantity:1,active:1,credits:100,signed:772,...props});
const open=(db,t="owner")=>db.batch([db.prepare("INSERT OR IGNORE INTO accounts(token) VALUES(?1)").bind(t)]);

test("notification first, duplicate delivery and lost acknowledgement credit once",async()=>{
  const db=database();await record(db,tx());await open(db);
  await Promise.all([record(db,tx()),record(db,tx())]);assert.equal((await state(db,"owner")).paid,100);
  await assert.rejects(record(db,tx({token:"another"})),/different-account/);
});
test("simultaneous spend, retry and operation reuse",async()=>{
  const db=database();await open(db);await record(db,tx());
  const id="a".repeat(32),id2="b".repeat(32);
  const both=await Promise.allSettled([spend(db,"owner",id,"shield_facet"),spend(db,"owner",id2,"trail_dots")]);
  assert.equal(both.filter(r=>r.status==="fulfilled").length,1);
  await spend(db,"owner",id,"shield_facet"); await assert.rejects(spend(db,"owner",id,"core_solar"),/operation-conflict/);
  assert.equal((await state(db,"owner")).paid,35);
});
test("refund debt and a later signed reversal survive reordered deliveries",async()=>{
  const db=database();await open(db);await record(db,tx());await spend(db,"owner","a".repeat(32),"shield_facet");
  await record(db,tx({active:0,credits:0,signed:800}));await record(db,tx());
  assert.equal((await state(db,"owner")).paid,-65);
  await record(db,tx({credits:50,signed:810}));assert.equal((await state(db,"owner")).paid,-15);
  await record(db,tx({signed:820}));assert.equal((await state(db,"owner")).paid,35);
});
test("permanent restore, refund, environment separation and deletion tombstones",async()=>{
  const sand=database(),prod=database();await open(sand);await open(prod);
  const perm=tx({product:"remove_ads",credits:0});
  await record(sand,perm);await record(sand,perm);assert.equal((await state(sand,"owner")).grants.remove_ads,1);
  assert.deepEqual((await state(prod,"owner")).grants,{});
  await record(sand,{...perm,active:0,signed:800});assert.equal((await state(sand,"owner")).grants.remove_ads,0);
  await Promise.all([close(sand,"owner"),close(prod,"owner")]);await close(sand,"owner");
  assert.equal(await record(sand,perm),null);await assert.rejects(state(sand,"owner"),/account-deleted/);
});
test("account tokens remain stable, unique per UID and independent from client state",async()=>{
  const secret=Buffer.alloc(32,7).toString("base64url");
  const a=await accountToken(secret,"a");
  assert.match(a,/^[0-9a-f]{8}-[0-9a-f]{4}-8[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  assert.equal(a,await accountToken(secret,"a"));assert.notEqual(a,await accountToken(secret,"b"));
});

test("wallet reads need no empty account and readiness is scoped to the credential",async()=>{
  const db=database();
  await db.batch([db.prepare("INSERT INTO store_readiness VALUES(?1,?2)").bind("credential-a",52)]);
  const fresh=await readWallet(db,"owner","credential-a");
  assert.deepEqual(fresh,{state:{revision:0,paid:0,owned:[],grants:{}},readyUntil:52});
  assert.equal((await readWallet(db,"owner","different")).readyUntil,0);
  await record(db,tx());
  assert.equal((await state(db,"owner")).revision,1);
});
