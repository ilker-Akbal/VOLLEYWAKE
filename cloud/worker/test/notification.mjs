import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { SignedDataVerifier } from "@apple/app-store-server-library/dist/jws_verification.js";
import root from "../apple-root.json" with {type:"json"};
import { appleSigningKey } from "../certificates.mjs";
import resolver from "../ocsp.mjs";
import { verifyApple } from "../apple.mjs";

test("real Apple sandbox TEST matches Apple's online verifier", {skip:!process.env.VOLLEY_APPLE_TEST_FILE}, async()=>{
  const jws=readFileSync(process.env.VOLLEY_APPLE_TEST_FILE,"utf8").trim();
  const official=new SignedDataVerifier([Buffer.from(root.der,"base64")],true,"Sandbox","com.gerigonder.arcade",6840165728);
  const expected=await official.verifyAndDecodeNotification(jws);
  assert.equal(expected.notificationType,"TEST");
  assert.deepEqual(await verifyApple("sandbox",jws,true),expected);
  await assert.rejects(verifyApple("production",jws,true),/different-application/);
  const [header,body,signature]=jws.split(".");
  const bytes=Buffer.from(signature,"base64url");bytes[0]^=1;
  await assert.rejects(verifyApple("sandbox",[header,body,bytes.toString("base64url")].join("."),true),/invalid-signature/);
});

test("both private OCSP answers are required for a newly verified chain", {skip:!process.env.VOLLEY_APPLE_TEST_FILE}, async()=>{
  const jws=readFileSync(process.env.VOLLEY_APPLE_TEST_FILE,"utf8").trim();
  const [head,body,sig]=jws.split(".");
  const chain=JSON.parse(Buffer.from(head,"base64url")).x5c;
  const checked=[];
  const binding={fetch(url,options){
    checked.push(JSON.parse(options.body).subject);
    return resolver.fetch(new Request(url,options));
  }};
  const key=await appleSigningKey(chain,null,true,binding);
  assert.equal(checked.length,2);
  assert.deepEqual(new Set(checked),new Set(chain.slice(0,2)));
  assert.ok(await crypto.subtle.verify({name:"ECDSA",hash:"SHA-256"},key,Buffer.from(sig,"base64url"),Buffer.from(head+"."+body)));
  for (const code of [400,503]) {
    const missing={fetch:async(url,options)=>JSON.parse(options.body).subject===chain[1]
      ? new Response(null,{status:code}) : binding.fetch(url,options)};
    await assert.rejects(appleSigningKey(chain,null,true,missing),error=>error.status===code);
  }
});
