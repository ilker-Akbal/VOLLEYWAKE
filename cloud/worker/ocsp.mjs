// Private Apple certificate and revocation verifier. Each result binds one chain link.
// Cache only successful, signed OCSP results for the exact certificate and issuer.
import { createHash, X509Certificate } from "node:crypto";
import { revocation, verifyCertificatePair } from "./certificates.mjs";
import { check, Failure } from "./identity.mjs";

const good = new Map();
export default {
  async fetch(request) {
    try {
      const path=new URL(request.url).pathname;
      check(request.method==="POST" && (path==="/pair" || path==="/check"),404,"unknown-route");
      const {subject,issuer,refresh,role}=await request.json();
      for (const value of [subject,issuer]) {
        check(typeof value==="string" && value.length<=11000,400,"invalid-apple-certificate");
      }
      // Older deployed callers use the private numeric OCSP-only response.
      if (path==="/check") {
        const cert=new X509Certificate(Buffer.from(subject,"base64"));
        const authority=new X509Certificate(Buffer.from(issuer,"base64"));
        return new Response(String(await revocation(cert,authority,Date.now())));
      }
      check(role==="leaf" || role==="intermediate",400,"invalid-role");
      const id=createHash("sha256").update(role).update(".").update(subject).update(".").update(issuer).digest("hex");
      const cached=good.get(id);
      if (cached && cached.until>Date.now()+(refresh ? 5*60000 : 0)) return Response.json(cached);
      const result=await verifyCertificatePair(role,subject,issuer);
      if (good.size>=32) good.delete(good.keys().next().value);
      good.set(id,result);
      return Response.json(result);
    } catch (error) {
      return new Response(null,{status:error instanceof Failure ? error.status : 503});
    }
  }
};
