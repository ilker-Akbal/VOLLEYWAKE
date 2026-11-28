"use strict";
const crypto = require("node:crypto");
const catalog = require("./catalog.json");
const hash = (text) => crypto.createHash("sha256").update(text).digest("hex");
const own = (data, key) => Object.prototype.hasOwnProperty.call(data, key);
class Rejected extends Error {}
function demand(ok, message) { if (!ok) throw new Rejected(message); }
const initial = () => ({stars:{}, upgrades:{}, gear:["pulse"], tuning:{}, credits:0, earned:0, paid:0, owned:[], grants:{}, revision:0});
function mergeProgress(state, progress) {
  demand(progress && typeof progress === "object", "invalid-progress");
  // A device may report its offline PvE progression. Purchase entitlements and currency use separate ledgers.
  for (let level=1; level<=300; level++) {
    const current = state.stars[level] || 0;
    const value = progress.stars?.[level] || 0;
    demand(Number.isInteger(value) && value>=0 && value<=3,"invalid-stars");
    if (!current && !value) break;
    state.stars[level] = Math.max(current,value);
  }
  for (const [id,limit] of Object.entries(catalog.upgrades)) {
    const rank = progress.upgrades?.[id] ?? 0;
    demand(Number.isInteger(rank) && rank>=0 && rank<=limit,"invalid-rank");
    if (rank) state.upgrades[id] = Math.max(state.upgrades[id] || 0,rank);
  }
  state.badges ||= [];
  for(const id of Object.keys(catalog.achievements)){
    if(progress.badges?.includes(id) && !state.badges.includes(id)) state.badges.push(id);
  }
  for (const id of catalog.gear) {
    if (!progress.gear?.includes(id)) continue;
    if (!state.gear.includes(id)) state.gear.push(id);
    const tune = progress.tuning?.[id] || 0;
    demand(Number.isInteger(tune) && tune>=0 && tune<=3,"invalid-tuning");
    state.tuning[id] = Math.max(state.tuning[id] || 0,tune);
  }
}
function creditAward(state, mode, report) {
  if (!report) return; // Older queued awards contain only crystals.
  const r=catalog.creditRules;
  for(const key of ["seconds","hits","kills","elites","bosses","sector","level","stars","collector"]) {
    demand(Number.isSafeInteger(report[key]) && report[key]>=0 && report[key]<=1000000,"invalid-battle");
  }
  demand(report.level<=300 && report.stars<=3 && report.collector<=4,"invalid-battle");
  let amount=0;
  if ((report.seconds>=r.min_seconds || report.bosses>0) && report.hits+report.kills>=2) {
    const active=Math.min(report.seconds,(report.hits+report.kills)*4);
    const rate=mode==="endless"?r.endless_rate:(mode==="boss_rush"?r.rush_rate:1);
    amount=Math.floor(active*r.active_per_second*rate)+report.kills*r.kill+report.elites*r.elite+
      report.bosses*(mode==="boss_rush"?r.rush_boss:r.boss);
    if(mode==="endless") amount+=Math.max(0,report.sector-1)*r.sector;
    if(mode==="boss_rush") amount+=report.bosses*r.ladder;
  }
  if(mode==="campaign" && report.level && report.stars) {
    state.creditedStars ||= {};
    const old=state.creditedStars[report.level]||0;
    amount+=r.win+Math.max(0,report.stars-old)*r.star;
    if(!old) amount+=r.first+(report.level%30===0?r.world:0);
    state.creditedStars[report.level]=Math.max(old,report.stars);
  }
  state.credits=(state.credits||0)+amount+Math.floor(amount*report.collector*0.04);
}
function advance(state, operation) {
  const id=operation.item, action=operation.action, n=operation.rank;
  const spec=action==="rank"?catalog.permanent[id]:catalog.equipment[id];
  demand(spec && ["rank","buy","tune"].includes(action) && Number.isSafeInteger(n),"invalid-upgrade");
  const rank=action==="rank"?(state.upgrades[id]||0):(state.tuning[id]||0);
  demand((action==="buy"? !state.gear.includes(id):rank===n) && Object.keys(state.stars).length>=spec.gate,"stale-upgrade");
  let cost=spec.price;
  if(action==="rank"){
    demand(rank<spec.cap,"stale-upgrade");
    cost=Math.round(spec.base*(1+0.17*rank+0.032*Math.max(0,rank-5)**2+0.085*Math.max(0,rank-14)**2));
  } else if(action==="tune"){
    demand(state.gear.includes(id) && rank<spec.tiers,"stale-upgrade");
    cost=Math.round((Math.max(100,spec.price)+70)*(1.2+1.35*rank+0.8*rank*rank));
  }
  const reserved=operation.local||0;
  demand(Number.isSafeInteger(reserved) && reserved>=0 && reserved<cost && (state.credits||0)>=cost-reserved,"insufficient");
  state.credits-=cost-reserved;
  if(action==="rank") state.upgrades[id]=rank+1;
  else if(action==="tune") state.tuning[id]=rank+1;
  else state.gear.push(id);
}
function laneOf(lane) {
  demand(["production","sandbox"].includes(lane),"invalid-environment");
  return lane;
}
function refs(db,uid,lane) {
  return { deleted: db.collection("deletedAccounts").doc(hash(uid)),
    state: db.collection("players").doc(uid).collection("wallets").doc(laneOf(lane)) };
}
async function apply(db,uid,lane,operation) {
  const ref = refs(db,uid,lane);
  return db.runTransaction(async tx => {
    const [dead,stored] = await tx.getAll(ref.deleted,ref.state);
    demand(!dead.exists,"account-deleted");
    const state = stored.exists ? stored.data() : initial();
    if (operation.kind === "sync") {
      const before = JSON.stringify(state);
      mergeProgress(state,operation.progress);
      const layout=operation.layout;
      if(layout && (operation.layout_revision||0)===(state.layoutRevision||0)){
        demand(Array.isArray(layout.weapons) && Array.isArray(layout.modules) && layout.selected &&
          [...layout.weapons,...layout.modules].every(id=>state.gear.includes(id)) &&
          layout.weapons.length>0 && layout.weapons.length<=3 && layout.modules.length<=3,"invalid-layout");
        const selected={};
        for(const slot of ["equipment","core","shield","trail"]) {
          const choice=layout.selected[slot];
          demand(typeof choice==="string" && /^[a-z_]{1,64}$/.test(choice),"invalid-layout");
          selected[slot]=choice;
        }
        const safe={weapons:layout.weapons,modules:layout.modules,selected};
        if(JSON.stringify(safe)!==JSON.stringify(state.layout)){
          state.layout=safe;state.layoutRevision=(state.layoutRevision||0)+1;
        }
      }
      if (before === JSON.stringify(state) && stored.exists) return state;
    } else if (["spend","award","advance"].includes(operation.kind)) {
      demand(/^[a-f0-9]{32}$/.test(operation.id),"invalid-operation");
      const rec = ref.state.collection("operations").doc(operation.id);
      const seen = await tx.get(rec);
      const intent = operation.kind === "spend" ? JSON.stringify([operation.item,operation.local||0]) :
        operation.kind==="advance" ? JSON.stringify([operation.item,operation.action,operation.rank,operation.local]) :
        JSON.stringify([operation.mode,operation.base,operation.first,operation.badges,operation.battle || null]);
      if (seen.exists) {
        demand(seen.get("kind")===operation.kind && seen.get("intent")===intent,"operation-conflict");
        return {...state, waived:seen.get("waived")===true};
      }
      let waived=false;
      if (operation.kind === "spend") {
        demand(own(catalog.prices,operation.item),"unknown-item");
        const local = operation.local || 0;
        demand(Number.isSafeInteger(local) && local >= 0 && local < catalog.prices[operation.item],"invalid-split");
        const price = catalog.prices[operation.item]-local;
        if (!state.owned.includes(operation.item)) {
          demand(state.earned+Math.max(0,state.paid)>=price,"insufficient");
          const free = Math.min(price,state.earned);
          state.earned -= free;
          state.paid -= price-free;
          // Legacy on-device contributions buy a local cosmetic; only a full verified wallet debit transfers ownership.
          if (local===0) state.owned.push(operation.item);
        } else { waived=true; }
      } else if (operation.kind==="advance") {
        advance(state,operation);
      } else {
        creditAward(state,operation.mode,operation.battle);
        const reward=catalog.rewards[operation.mode];
        demand(reward && Number.isSafeInteger(operation.base) && operation.base>=0 &&
          operation.base<=Math.ceil(reward.cap*1.3) && typeof operation.first==="boolean" &&
          Array.isArray(operation.badges) && operation.badges.length<=Object.keys(catalog.achievements).length,"invalid-reward");
        state.earned+=operation.base;
        state.milestones ||= [];
        const once=(id,amount)=>{if(!state.milestones.includes(id)){state.milestones.push(id);state.earned+=amount;}};
        if(operation.first) once("trial/"+operation.mode,reward.first);
        for(const badge of operation.badges) {
          demand(own(catalog.achievements,badge),"invalid-achievement");
          once("badge/"+badge,catalog.achievements[badge]);
        }
      }
      tx.create(rec,{kind:operation.kind,intent,waived});
      state.revision++;
      tx.set(ref.state,state);
      return {...state,waived};
    } else { demand(false,"unknown-operation"); }
    state.revision++;
    tx.set(ref.state,state);
    return state;
  });
}
// Called exclusively with a fresh response independently verified against Apple or Google.
async function purchase(db,uid,proof) {
  demand(own(catalog.products,proof.product) && Number.isSafeInteger(proof.qty) && proof.qty>=0 && proof.qty<=2147483647,"invalid-product");
  const sku = catalog.products[proof.product];
  demand(sku.kind!=="permanent" || proof.qty<=1,"invalid-quantity");
  const index = db.collection("storeTransactions").doc(hash(proof.platform+":"+laneOf(proof.lane)+":"+proof.id));
  return db.runTransaction(async tx=>{
    const old = await tx.get(index);
    const owner = old.exists ? old.get("uid") : uid;
    demand(owner && (!uid || owner === uid),"different-account");
    const ref = refs(db,owner,proof.lane);
    const [dead,stored] = await tx.getAll(ref.deleted,ref.state);
    demand(!dead.exists,"account-deleted");
    const state = stored.exists ? stored.data() : initial();
    if (old.exists) demand(old.get("product")===proof.product,"different-product");
    const oldQty = old.exists ? old.get("qty") : 0;
    // A refund is final for this one-time transaction. Delayed purchase messages cannot resurrect it.
    const qty = old.exists ? Math.min(oldQty,proof.qty) : proof.qty;
    if (old.exists && qty===oldQty) return state;
    state.paid += (qty-oldQty)*sku.crystals;
    if (sku.kind === "permanent") state.grants[proof.product] = (state.grants[proof.product]||0)+qty-oldQty;
    state.revision++;
    tx.set(ref.state,state);
    tx.set(index,{uid:owner,product:proof.product,qty});
    return state;
  });
}
async function erase(db,auth,uid) {
  const ref=db.collection("players").doc(uid);
  // The tombstone is committed before purging. Authenticated stale/offline requests cannot recreate the profile.
  await refs(db,uid,"production").deleted.set({deleted:true});
  await db.recursiveDelete(ref);
  const receipts = db.collection("storeTransactions").where("uid","==",uid);
  while (true) {
    const set=await receipts.limit(200).get();
    if (set.empty) break;
    const batch=db.batch();
    for (const doc of set.docs) batch.update(doc.ref,{uid:null});
    await batch.commit();
  }
  try { await auth.deleteUser(uid); } catch (error) { if (error.code!=="auth/user-not-found") throw error; }
}
module.exports = {apply,purchase,erase,demand,Rejected,hash};
