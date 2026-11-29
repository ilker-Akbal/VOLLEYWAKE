import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { SignedDataVerifier } from "@apple/app-store-server-library/dist/jws_verification.js";
import root from "../apple-root.json" with {type:"json"};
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
