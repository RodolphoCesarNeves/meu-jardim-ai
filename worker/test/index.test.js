import test from "node:test";
import assert from "node:assert/strict";
import worker, { extractModelText, normalizeAnalysis } from "../src/index.js";

test("normaliza campos, limites e listas da resposta", () => {
  const result = normalizeAnalysis({ commonName: "Jiboia", healthScore: 140, identificationConfidence: -2, observedSigns: ["folha amarela", 3] });
  assert.equal(result.commonName, "Jiboia");
  assert.equal(result.healthScore, 100);
  assert.equal(result.identificationConfidence, 0);
  assert.deepEqual(result.observedSigns, ["folha amarela"]);
  assert.deepEqual(result.careRecommendations, []);
});

test("extrai texto da resposta Gemini", () => {
  assert.equal(extractModelText({ candidates: [{ content: { parts: [{ text: '{"ok":' }, { text: 'true}' }] } }] }), '{"ok":true}');
  assert.throws(() => extractModelText({ candidates: [] }));
});

test("health endpoint reports configured state without exposing secret", async () => {
  const response = await worker.fetch(new Request("https://worker.test/health"), { GEMINI_API_KEY: "secret" });
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: "ok", service: "meu-jardim-ai", ai: true });
});

test("rejects unsupported methods and invalid image without provider call", async () => {
  const env = { GEMINI_API_KEY: "secret" };
  const method = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", { method: "GET" }), env);
  assert.equal(method.status, 404);
  const invalid = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ imageBase64: "abcd", mimeType: "image/gif" }) }), env);
  assert.equal(invalid.status, 415);
  assert.equal((await invalid.json()).error.code, "UNSUPPORTED_IMAGE");
});

test("preflight returns CORS headers", async () => {
  const response = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", { method: "OPTIONS", headers: { origin: "https://example.test" } }), {});
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("access-control-allow-origin"), "https://example.test");
});
