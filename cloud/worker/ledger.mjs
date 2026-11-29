import catalog from "../functions/catalog.json" with {type:"json"};
import { check } from "./identity.mjs";

const balance = "(SELECT COALESCE(SUM(credits),0) FROM receipts WHERE token=?1) - (SELECT COALESCE(SUM(cost),0) FROM spends WHERE token=?1)";
export async function state(db, token) {
  const [account, money, owned, grants] = await db.batch([
    db.prepare("SELECT revision,closed FROM accounts WHERE token=?1").bind(token),
    db.prepare("SELECT "+balance+" AS paid").bind(token),
    db.prepare("SELECT item FROM spends WHERE token=?1 ORDER BY item").bind(token),
    db.prepare("SELECT product,SUM(active) AS n FROM receipts WHERE token=?1 AND product IN ('remove_ads','starter_pack') GROUP BY product").bind(token)
  ]);
  check(account.results[0] && !account.results[0].closed,409,"account-deleted");
  return {revision:account.results[0].revision, paid:money.results[0].paid, owned:owned.results.map(r=>r.item),
    grants:Object.fromEntries(grants.results.map(r=>[r.product,r.n]))};
}
export async function record(db, tx) {
  // One atomic mutation. Both callbacks and interrupted client deliveries take this path.
  const rows = await db.batch([
    db.prepare(`INSERT INTO receipts(id,token,product,quantity,active,credits,signed_ms)
      SELECT ?1,?2,?3,?4,?5,?6,?7 WHERE NOT EXISTS(SELECT 1 FROM accounts WHERE token=?2 AND closed=1)
      ON CONFLICT(id) DO UPDATE SET active=excluded.active,credits=excluded.credits,signed_ms=excluded.signed_ms
      WHERE receipts.token=excluded.token AND receipts.product=excluded.product AND receipts.quantity=excluded.quantity
      AND (excluded.signed_ms>receipts.signed_ms OR (excluded.signed_ms=receipts.signed_ms AND excluded.credits<=receipts.credits AND excluded.active<=receipts.active AND (excluded.credits<receipts.credits OR excluded.active<receipts.active)))`)
      .bind(tx.id,tx.token,tx.product,tx.quantity,tx.active,tx.credits,tx.signed),
    db.prepare("SELECT token,product,quantity,active FROM receipts WHERE id=?1").bind(tx.id)
  ]);
  const row = rows[1].results[0];
  if (!row) return null; // A deletion tombstone wins even over an in-flight lookup.
  check(row.token === tx.token && row.product === tx.product && row.quantity === tx.quantity,409,"different-account");
  return row;
}
export async function spend(db, token, op, item) {
  check(typeof op === "string" && /^[a-f0-9]{32}$/.test(op) && Object.hasOwn(catalog.prices,item),400,"invalid-spend");
  const cost = catalog.prices[item];
  const [insert, match, own] = await db.batch([
    db.prepare(`INSERT INTO spends(token,operation,item,cost) SELECT ?1,?2,?3,?4
      WHERE EXISTS(SELECT 1 FROM accounts WHERE token=?1 AND closed=0) AND (${balance}) >= ?4
      ON CONFLICT DO NOTHING`).bind(token,op,item,cost),
    db.prepare("SELECT item FROM spends WHERE token=?1 AND operation=?2").bind(token,op),
    db.prepare("SELECT item FROM spends WHERE token=?1 AND item=?2").bind(token,item)
  ]);
  check(!match.results.length || match.results[0].item===item,409,"operation-conflict");
  check(insert.meta.changes || own.results.length,409,"insufficient");
}
export async function close(db, token) {
  await db.batch([
    db.prepare("INSERT INTO accounts(token,closed) VALUES(?1,1) ON CONFLICT(token) DO UPDATE SET closed=1").bind(token),
    db.prepare("DELETE FROM receipts WHERE token=?1").bind(token),
    db.prepare("DELETE FROM spends WHERE token=?1").bind(token)
  ]);
}
