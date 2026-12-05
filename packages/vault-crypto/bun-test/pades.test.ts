import { expect, test } from "bun:test";
import { createPrivateKey, sign, X509Certificate } from "node:crypto";
import { PDFDocument } from "pdf-lib";
import { createPadesCms } from "../src/pades-cms";
import { extractClinicalPdfSignature, prepareClinicalPdf } from "../src/clinical-pdf";
import fixture from "./fixtures/synthetic-pades.json";

const root = Buffer.from(fixture.root, "base64");
const leaf = Buffer.from(fixture.leaf, "base64");
const key = createPrivateKey({
  key: Buffer.from(fixture.testPrivateKey, "base64"),
  format: "der",
  type: "pkcs8",
});
const at = new Date(new X509Certificate(leaf).validFrom);
at.setTime(at.getTime() + 60000);
const trust = { roots: [root], intermediates: [], crls: [Buffer.from(fixture.fresh, "base64")] };
const rawSign = (bytes: Uint8Array) => Promise.resolve(sign("sha256", bytes, key));

test("builds and verifies a complete AD-RB PDF with certified identity and fresh CRL", async () => {
  const doc = await PDFDocument.create();
  doc.addPage().drawText("Synthetic clinical document");
  const prepared = await prepareClinicalPdf(await doc.save(), "Synthetic test", at);
  const result = await createPadesCms(prepared.content, leaf, "12345678909", trust, rawSign, at);
  const pdf = prepared.embed(result.cms);
  const extracted = await extractClinicalPdfSignature(pdf);
  expect(extracted.content).toEqual(prepared.content);
  expect(extracted.cms).toEqual(result.cms);
  expect(result.policyOid).toBe("2.16.76.1.7.1.11.1.3");
  expect(result.evidence.crls).toHaveLength(1);
  await expect(
    extractClinicalPdfSignature(Buffer.concat([pdf, Buffer.from("\n%extra")])),
  ).rejects.toThrow();
  await expect(prepareClinicalPdf(pdf, "Synthetic test", at)).rejects.toThrow();
});

test("rejects wrong CPF, revoked, stale and untrusted certs before raw signing", async () => {
  const content = Buffer.from("test");
  await expect(createPadesCms(content, leaf, "12345678901", trust, rawSign, at)).rejects.toThrow();
  await expect(
    createPadesCms(
      content,
      leaf,
      "12345678909",
      { ...trust, crls: [Buffer.from(fixture.revoked, "base64")] },
      rawSign,
      at,
    ),
  ).rejects.toThrow();
  await expect(
    createPadesCms(content, leaf, "12345678909", { ...trust, roots: [] }, rawSign, at),
  ).rejects.toThrow();
  await expect(
    createPadesCms(content, leaf, "12345678909", { ...trust, crls: [] }, rawSign, at),
  ).rejects.toThrow();
  await expect(
    createPadesCms(
      content,
      leaf,
      "12345678909",
      trust,
      () => Promise.resolve(Buffer.alloc(256)),
      at,
    ),
  ).rejects.toThrow();
});
