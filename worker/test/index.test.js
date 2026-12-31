import test, { beforeEach } from "node:test";
import assert from "node:assert/strict";
import worker, { extractModelText, normalizeAnalysis, resetProviderHealth, safeDiagnosticMessage } from "../src/index.js";
beforeEach(() => resetProviderHealth());

const analysis = {
  commonName: "Jiboia", scientificName: "Epipremnum aureum",
  identificationConfidence: 91, healthScore: 82,
  observedSigns: ["Folhas verdes visíveis"], possibleIssues: [],
  careRecommendations: ["Manter luz indireta"],
  isFruitBearing: false, fruitingMonths: [], harvestMonths: [],
  uncertainty: "Avaliação visual limitada à fotografia.",
};
const gemini = { candidates: [{ content: { parts: [{ text: JSON.stringify(analysis) }] } }] };
const compatible = { choices: [{ message: { content: JSON.stringify(analysis) } }] };
const makeRequest = (imageBase64) => new Request("https://worker.test/v1/analyze-plant", {
  method: "POST", headers: { "content-type": "application/json" },
  body: JSON.stringify({ imageBase64: imageBase64 || "AQIDBA==", mimeType: "image/jpeg", knownName: "Jiboia" }),
});


test("sanitizes provider diagnostics without exposing credentials or long payloads", () => {
  const message = "HTTP 503 Bearer abc.def-secret api_key=private-secret payload " + "A".repeat(160);
  const safe = safeDiagnosticMessage(new Error(message));
  assert.match(safe, /HTTP 503/);
  assert.match(safe, /Bearer \[REDACTED\]/);
  assert.match(safe, /api_key=\[REDACTED\]/);
  assert.match(safe, /\[REDACTED_LONG_VALUE\]/);
  assert.doesNotMatch(safe, /abc\.def-secret|private-secret|A{100}/);
  assert.ok(safe.length <= 220);
});

test("sanitizes multiline provider errors and handles missing messages", () => {
  assert.equal(safeDiagnosticMessage(new Error("upstream failed\nrequest aborted")), "upstream failed request aborted");
  assert.equal(safeDiagnosticMessage({}), "Erro sem mensagem.");
});

test("normalizes and validates model output", () => {
  const value = normalizeAnalysis({ ...analysis, commonName: "Mangueira", scientificName: "Mangifera indica", isFruitBearing: true, fruitingMonths: [9, 10, 9, 13, 0], harvestMonths: [12, 1, 12], healthScore: 140, identificationConfidence: -2, observedSigns: ["sinal", 3] });
  assert.equal(value.healthScore, 100);
  assert.equal(value.identificationConfidence, 0);
  assert.deepEqual(value.observedSigns, ["sinal"]);
  assert.equal(value.isFruitBearing, true);
  assert.deepEqual(value.fruitingMonths, [9, 10]);
  assert.deepEqual(value.harvestMonths, [1, 12]);
  assert.throws(() => normalizeAnalysis({ commonName: "Jiboia" }), /incompleta/);
});
test("defaults fruiting calendar safely for non-fruit-bearing or unknown plants", () => {
  const value = normalizeAnalysis({ ...analysis, isFruitBearing: false, fruitingMonths: [2], harvestMonths: [3] });
  assert.equal(value.isFruitBearing, false);
  assert.deepEqual(value.fruitingMonths, []);
  assert.deepEqual(value.harvestMonths, []);
});
test("extracts Gemini text", () => {
  assert.equal(extractModelText({ candidates: [{ content: { parts: [{ text: '{"ok":true}' }] } }] }), '{"ok":true}');
  assert.throws(() => extractModelText({ candidates: [] }));
});
test("health lists configured providers but never credentials", async () => {
  const response = await worker.fetch(new Request("https://worker.test/health"), {
    GEMINI_API_KEY: "secret", GROQ_API_KEY: "secret2", OPENROUTER_API_KEY: "secret3",
    AI: { run: async () => ({ response: "{}" }) },
  });
  const body = await response.json();
  assert.deepEqual(body.providers.map((x) => x.name), ["gemini", "groq", "cloudflare", "openrouter"]);
  assert.doesNotMatch(JSON.stringify(body), /secret/);
});
test("rejects invalid image and unsupported methods before provider calls", async () => {
  const invalid = await worker.fetch(makeRequest("abc"), { GEMINI_API_KEY: "secret" });
  assert.equal(invalid.status, 400);
  const missing = await worker.fetch(new Request("https://worker.test/nope"), {});
  assert.equal(missing.status, 404);
});
test("preflight returns CORS headers", async () => {
  const response = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", { method: "OPTIONS", headers: { origin: "https://example.test" } }), {});
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("access-control-allow-origin"), "https://example.test");
});
test("Gemini is primary and returns normalized analysis", async () => {
  const original = globalThis.fetch; let url = "";
  globalThis.fetch = async (target) => { url = String(target); return new Response(JSON.stringify(gemini)); };
  try {
    const response = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "secret" });
    const body = await response.json();
    assert.equal(response.status, 200); assert.equal(body.provider, "gemini");
    assert.equal(body.data.commonName, "Jiboia"); assert.match(url, /gemini-3\.8-flash:generateContent$/);
  } finally { globalThis.fetch = original; }
});
test("falls back from Gemini quota to Groq vision", async () => {
  const original = globalThis.fetch; let calls = 0;
  globalThis.fetch = async (url, options) => {
    calls++;
    if (String(url).includes("generativelanguage")) return new Response(JSON.stringify({ error: { status: "RESOURCE_EXHAUSTED" } }), { status: 429 });
    const body = JSON.parse(options.body);
    assert.equal(body.model, "qwen/qwen3.8-27b");
    assert.equal(body.messages[1].content[1].image_url.url, "data:image/jpeg;base64,AQIDBA==");
    return new Response(JSON.stringify(compatible));
  };
  try {
    const response = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "g", GROQ_API_KEY: "q" });
    const body = await response.json();
    assert.equal(response.status, 200); assert.equal(body.provider, "groq");
    assert.equal(body.fallbackUsed, true); assert.equal(body.providerAttempts[0].status, 429);
    assert.equal(calls, 2);
  } finally { globalThis.fetch = original; }
});
test("falls back to Cloudflare Workers AI after Gemini and Groq failures", async () => {
  const original = globalThis.fetch; let imageLength = 0;
  globalThis.fetch = async (url) => new Response(JSON.stringify({ error: { status: "RESOURCE_EXHAUSTED" } }), { status: 429 });
  try {
    const response = await worker.fetch(makeRequest(), {
      GEMINI_API_KEY: "g", GROQ_API_KEY: "q",
      AI: { run: async (model, input) => {
        assert.equal(model, "@cf/qwen/qwen3.8-27b");
        imageLength = input.messages[1].content[1].image.length;
        return { response: JSON.stringify(analysis) };
      } },
    });
    const body = await response.json();
    assert.equal(response.status, 200); assert.equal(body.provider, "cloudflare");
    assert.equal(imageLength, 4);
  } finally { globalThis.fetch = original; }
});
test("uses OpenRouter free vision router as final fallback", async () => {
  const original = globalThis.fetch; let count = 0;
  globalThis.fetch = async (url, options) => {
    count++;
    if (String(url).includes("generativelanguage") || String(url).includes("groq.com")) return new Response(JSON.stringify({ error: { status: "RESOURCE_EXHAUSTED" } }), { status: 429 });
    const requestBody = JSON.parse(options.body);
    assert.equal(requestBody.model, "openrouter/free");
    assert.equal(requestBody.messages[1].content[1].image_url.url, "data:image/jpeg;base64,AQIDBA==");
    assert.deepEqual(requestBody.response_format, { type: "json_object" });
    return new Response(JSON.stringify(compatible));
  };
  try {
    const response = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "g", GROQ_API_KEY: "q", OPENROUTER_API_KEY: "o" });
    const body = await response.json();
    assert.equal(response.status, 200); assert.equal(body.provider, "openrouter"); assert.equal(count, 3);
  } finally { globalThis.fetch = original; }
});
test("returns safe metadata when all providers exhaust quota", async () => {
  const original = globalThis.fetch;
  globalThis.fetch = async () => new Response(JSON.stringify({ error: { status: "RESOURCE_EXHAUSTED" } }), { status: 429 });
  try {
    const response = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "private-secret" });
    const body = await response.json();
    assert.equal(response.status, 503); assert.equal(body.error.code, "AI_PROVIDERS_EXHAUSTED");
    assert.equal(body.error.providerAttempts[0].status, 429);
    assert.doesNotMatch(JSON.stringify(body), /private-secret/);
  } finally { globalThis.fetch = original; }
});

test("opens a temporary circuit after provider quota exhaustion", async () => {
  const original = globalThis.fetch; let calls = 0;
  globalThis.fetch = async () => {
    calls++;
    return new Response(JSON.stringify({ error: { status: "RESOURCE_EXHAUSTED" } }), { status: 429 });
  };
  try {
    const first = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "g" });
    const second = await worker.fetch(makeRequest(), { GEMINI_API_KEY: "g" });
    const firstBody = await first.json(), secondBody = await second.json();
    assert.equal(first.status, 503);
    assert.equal(second.status, 503);
    assert.equal(calls, 1, "the provider must not be called again during cooldown");
    assert.equal(secondBody.error.providerAttempts[0].code, "CIRCUIT_OPEN");
    const health = await worker.fetch(new Request("https://worker.test/health"), { GEMINI_API_KEY: "g" });
    const healthBody = await health.json();
    assert.ok(healthBody.providers[0].cooldownSeconds > 0);
    assert.doesNotMatch(JSON.stringify(healthBody), /(^|[^a-z])g([^a-z]|$)/i);
    assert.ok(firstBody.error.providerAttempts[0].retryAfterSeconds >= 60);
  } finally {
    globalThis.fetch = original;
    resetProviderHealth();
  }
});
