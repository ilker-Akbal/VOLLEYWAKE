// Deploy only to a disposable QA Worker with a sandbox D1 binding. The local
// prefix keeps every simulated post-verification record outside all live wallets.
import {record, state} from "../ledger.mjs";

const tx = {token:"delivery-fixture", id:"redelivery-100", product:"crystals_100",
            quantity:1, active:1, credits:100, signed:1};

export default {
  async fetch(request, env) {
    if (request.method!=="POST" || request.headers.get("X-QA-Key")!==env.QA_KEY) {
      return new Response(null,{status:404});
    }
    const db={
      prepare(sql) { return env.SANDBOX.prepare(sql.replace(/\b(accounts|spends|receipts)\b/g,"qa18_delivery_$1")); },
      batch(statements) { return env.SANDBOX.batch(statements); }
    };
    const path=new URL(request.url).pathname;
    if (path==="/cpu") return new Response("Worker exceeded resource limits (1102 fixture)",{status:503});
    if (path==="/quota") return new Response("D1 quota fixture",{status:429});
    if (path==="/state") return Response.json(await state(db,tx.token));
    if (path!=="/purchase" && path!=="/disconnect") return new Response(null,{status:404});
    await record(db,tx);
    const wallet=await state(db,tx.token);
    if (path==="/purchase") return Response.json(wallet);
    // The QA client closes the connection after this marker and before the JSON.
    const encoder=new TextEncoder();
    return new Response(new ReadableStream({async start(controller) {
      controller.enqueue(encoder.encode("committed\n"));
      await new Promise(resolve=>setTimeout(resolve,2000));
      controller.enqueue(encoder.encode(JSON.stringify(wallet)));
      controller.close();
    }}));
  }
};
