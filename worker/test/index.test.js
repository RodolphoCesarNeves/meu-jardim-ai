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

test("uses low thinking effort and a bounded response for image analysis", async () => {
  const originalFetch = globalThis.fetch;
  let providerRequest;
  globalThis.fetch = async (url, options) => {
    providerRequest = { url: String(url), body: JSON.parse(options.body) };
    return new Response(JSON.stringify({
      candidates: [{ content: { parts: [{ text: JSON.stringify({
        commonName: "Jiboia",
        scientificName: "Epipremnum aureum",
        identificationConfidence: 90,
        healthScore: 80,
        observedSigns: [],
        possibleIssues: [],
        careRecommendations: ["Luz indireta"],
        uncertainty: "Avaliação visual.",
      }) }] } }],
    }), { status: 200, headers: { "content-type": "application/json" } });
  };

  try {
    const response = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ imageBase64: "AQIDBA==", mimeType: "image/jpeg" }),
    }), { GEMINI_API_KEY: "test-secret" });
    assert.equal(response.status, 200);
    assert.match(providerRequest.url, /gemini-3\.8-flash:generateContent$/);
    assert.equal(providerRequest.body.generationConfig.thinkingConfig.thinkingLevel, "LOW");
    assert.equal(providerRequest.body.generationConfig.maxOutputTokens, 2048);
    assert.equal(providerRequest.body.generationConfig.responseMimeType, "application/json");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

async function withProviderResponse(status, payload, env = { GEMINI_API_KEY: "test-secret" }) {
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () => new Response(JSON.stringify(payload), {
    status, headers: { "content-type": "application/json" },
  });
  try {
    return await worker.fetch(new Request("https://worker.test/v1/analyze-plant", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ imageBase64: "AQIDBA==", mimeType: "image/jpeg" }),
    }), env);
  } finally {
    globalThis.fetch = originalFetch;
  }
}

test("classifies unavailable model separately from general provider outage", async () => {
  const response = await withProviderResponse(404, {
    error: { status: "NOT_FOUND", message: "models/invalid-model not found" },
  }, { GEMINI_API_KEY: "test-secret", GEMINI_MODEL: "invalid-model" });
  const body = await response.json();
  assert.equal(response.status, 502);
  assert.equal(body.error.code, "AI_MODEL_NOT_FOUND");
  assert.equal(body.error.providerStatus, 404);
  assert.equal(body.error.providerCode, "NOT_FOUND");
  assert.doesNotMatch(JSON.stringify(body), /test-secret/);
});

test("classifies invalid provider request", async () => {
  const response = await withProviderResponse(400, {
    error: { status: "INVALID_ARGUMENT", message: "unsupported parameter" },
  });
  const body = await response.json();
  assert.equal(body.error.code, "AI_INVALID_REQUEST");
  assert.equal(body.error.providerStatus, 400);
});

test("classifies temporary Google capacity errors with retryable HTTP status", async () => {
  const response = await withProviderResponse(503, {
    error: { status: "UNAVAILABLE", message: "temporarily overloaded" },
  });
  const body = await response.json();
  assert.equal(response.status, 503);
  assert.equal(body.error.code, "AI_TEMPORARILY_UNAVAILABLE");
  assert.equal(body.error.providerStatus, 503);
});

test("honors configured model from Cloudflare Worker variables", async () => {
  const originalFetch = globalThis.fetch;
  let requestedUrl = "";
  globalThis.fetch = async (url) => {
    requestedUrl = String(url);
    return new Response(JSON.stringify({
      candidates: [{ content: { parts: [{ text: JSON.stringify({
        commonName: "Jiboia", scientificName: "Epipremnum aureum",
        identificationConfidence: 90, healthScore: 80,
        observedSigns: [], possibleIssues: [], careRecommendations: [],
        uncertainty: "Avaliação visual.",
      }) }] } }],
    }), { status: 200, headers: { "content-type": "application/json" } });
  };
  try {
    const response = await worker.fetch(new Request("https://worker.test/v1/analyze-plant", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ imageBase64: "AQIDBA==", mimeType: "image/jpeg" }),
    }), { GEMINI_API_KEY: "test-secret", GEMINI_MODEL: "gemini-3.8-flash" });
    assert.equal(response.status, 200);
    assert.match(requestedUrl, /models\/gemini-3\.8-flash:generateContent$/);
    assert.equal((await response.json()).model, "gemini-3.8-flash");
  } finally {
    globalThis.fetch = originalFetch;
  }
});
