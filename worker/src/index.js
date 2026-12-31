const MAX_IMAGE_BYTES = 6 * 1024 * 1024;
const ALLOWED_MIME_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const DEFAULT_MODELS = {
  gemini: "gemini-3.8-flash",
  groq: "qwen/qwen3.8-27b",
  cloudflare: "@cf/qwen/qwen3.8-27b",
  openrouter: "openrouter/free",
};
const PROVIDER_TIMEOUT_MS = 11000;
const TOTAL_TIMEOUT_MS = 44000;
const CIRCUIT_COOLDOWNS_MS = { quota: 60000, server: 30000, network: 15000 };
const providerCooldowns = new Map();

export function resetProviderHealth() { providerCooldowns.clear(); }
function providerKey(provider) { return provider.name + ":" + provider.model; }
export function safeDiagnosticMessage(error) {
  const raw = error && typeof error.message === "string" ? error.message : "Erro sem mensagem.";
  return raw
    .replace(/Bearer\s+[A-Za-z0-9._~+/=-]+/gi, "Bearer [REDACTED]")
    .replace(/((?:api[_-]?key|authorization|token)\s*[:=]\s*)[^\s,;]+/gi, "$1[REDACTED]")
    .replace(/[A-Za-z0-9+/=_-]{100,}/g, "[REDACTED_LONG_VALUE]")
    .replace(/[\r\n\t]+/g, " ")
    .trim()
    .slice(0, 220);
}
function cooldownFor(error) {
  if (error.status === 429 || error.code === "RESOURCE_EXHAUSTED") return CIRCUIT_COOLDOWNS_MS.quota;
  if (error.status >= 500 && error.status < 600) return CIRCUIT_COOLDOWNS_MS.server;
  if (error.status === 0 || error.code === "NETWORK_ERROR" || error.code === "TIMEOUT") return CIRCUIT_COOLDOWNS_MS.network;
  return 0;
}
const PROMPT = [
  "Você é especialista em horticultura e fitossanidade. Analise cuidadosamente a fotografia e o contexto.",
  "Retorne somente JSON válido com as chaves commonName, scientificName, identificationConfidence, healthScore, observedSigns, possibleIssues, careRecommendations, uncertainty, isFruitBearing, fruitingMonths, harvestMonths.",
  "Informe se a espécie identificada é frutífera. Se for, fruitingMonths deve conter os meses (1 a 12) em que normalmente começa a frutificação e harvestMonths os meses de colheita, considerando a sazonalidade regional brasileira quando houver base confiável.",
  "Não confunda floração com frutificação ou maturação. Se a espécie não for frutífera ou não houver segurança para estimar o período, retorne isFruitBearing false e listas vazias. Os períodos são estimativas e podem variar por cultivar e clima local.",
  "Confiança e saúde são inteiros de 0 a 100. Não invente sintomas, pragas ou doenças. Separe sinais realmente visíveis de hipóteses.",
  "Se a espécie não puder ser identificada com segurança, use Não identificada e confiança baixa.",
  "Se a foto não mostrar folhas ou partes diagnósticas, declare essa limitação e não conclua sobre a saúde.",
  "A pontuação de saúde deve refletir apenas sinais visíveis, não a aparência do substrato ou do vaso.",
  "Não prescreva pesticidas, doses químicas ou fertilização específica sem evidência suficiente. A avaliação não substitui profissional."
].join(" ");

function json(data, status, origin) {
  return new Response(status === 204 ? null : JSON.stringify(data), {
    status: status || 200,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "access-control-allow-origin": origin || "*",
      "access-control-allow-methods": "POST, OPTIONS, GET",
      "access-control-allow-headers": "content-type",
      vary: "Origin",
    },
  });
}
function clampScore(value) {
  const n = Number(value);
  return Number.isFinite(n) ? Math.max(0, Math.min(100, Math.round(n))) : 0;
}
function normalizeMonths(value) {
  return Array.isArray(value)
    ? [...new Set(value.map(Number).filter((month) => Number.isInteger(month) && month >= 1 && month <= 12))].sort((a, b) => a - b)
    : [];
}
function cleanList(value) {
  return Array.isArray(value) ? value.filter((x) => typeof x === "string").slice(0, 8).map((x) => x.slice(0, 500)) : [];
}
export function normalizeAnalysis(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) throw new Error("Resposta da IA inválida.");
  const commonName = typeof value.commonName === "string" ? value.commonName.trim().slice(0, 160) : "";
  const scientificName = typeof value.scientificName === "string" ? value.scientificName.trim().slice(0, 160) : "";
  const uncertainty = typeof value.uncertainty === "string" ? value.uncertainty.trim().slice(0, 1200) : "";
  if (!commonName || !scientificName || !uncertainty) throw new Error("Resposta da IA incompleta.");
  return {
    commonName, scientificName,
    identificationConfidence: clampScore(value.identificationConfidence),
    healthScore: clampScore(value.healthScore),
    observedSigns: cleanList(value.observedSigns),
    possibleIssues: cleanList(value.possibleIssues),
    careRecommendations: cleanList(value.careRecommendations),
    uncertainty,
    isFruitBearing: value.isFruitBearing === true,
    fruitingMonths: value.isFruitBearing === true ? normalizeMonths(value.fruitingMonths) : [],
    harvestMonths: value.isFruitBearing === true ? normalizeMonths(value.harvestMonths) : [],
  };
}
function parseJsonText(text) {
  if (typeof text !== "string" || !text.trim()) throw new Error("A IA retornou uma resposta vazia.");
  const cleaned = text.trim().replace(/^\x60\x60\x60(?:json)?\s*/i, "").replace(/\s*\x60\x60\x60$/, "");
  const start = cleaned.indexOf("{"), end = cleaned.lastIndexOf("}");
  if (start < 0 || end <= start) throw new Error("A IA não retornou JSON válido.");
  return JSON.parse(cleaned.slice(start, end + 1));
}
export function extractModelText(payload) {
  const parts = payload && payload.candidates && payload.candidates[0] && payload.candidates[0].content && payload.candidates[0].content.parts;
  if (!Array.isArray(parts)) throw new Error("A IA não retornou conteúdo.");
  const text = parts.map((part) => part && part.text || "").join("").trim();
  if (!text) throw new Error("A IA retornou uma resposta vazia.");
  return text;
}
function extractCompatibleText(payload) {
  const content = payload && payload.choices && payload.choices[0] && payload.choices[0].message && payload.choices[0].message.content;
  if (typeof content === "string") return content;
  if (Array.isArray(content)) return content.map((part) => part.text || "").join("\n");
  return payload.response || payload.output_text || payload.result && payload.result.response || "";
}
function imageBytes(base64) {
  const binary = atob(base64), bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}
function providerError(provider, status, payload) {
  const error = new Error(payload && payload.error && payload.error.message || provider + " retornou HTTP " + status + ".");
  error.provider = provider;
  error.status = status;
  error.code = payload && payload.error && (payload.error.status || payload.error.code) || "UNKNOWN";
  return error;
}
async function fetchJson(url, options, provider, timeoutMs) {
  const controller = new AbortController(), timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetch(url, Object.assign({}, options, { signal: controller.signal }));
    const payload = await response.json().catch(() => ({}));
    if (!response.ok) throw providerError(provider, response.status, payload);
    return payload;
  } catch (error) {
    if (error.name === "AbortError") {
      error = new Error(provider + " excedeu o tempo limite.");
      error.status = 504; error.code = "TIMEOUT";
    }
    if (!error.provider) { error.provider = provider; error.status = error.status || 0; error.code = error.code || "NETWORK_ERROR"; }
    throw error;
  } finally { clearTimeout(timer); }
}
function contextFor(body) {
  return [
    "Nome informado: " + String(body.knownName || "não informado").slice(0, 160),
    "Nome científico: " + String(body.scientificName || "não informado").slice(0, 160),
    "Ambiente: " + String(body.environment || "não informado").slice(0, 120),
    "Última rega: " + String(body.lastWatering || "não informado").slice(0, 120),
    "Observações: " + String(body.observations || "não informado").slice(0, 1000),
  ].join("\n");
}
function configuredProviders(env) {
  const result = [];
  if (env.GEMINI_API_KEY) result.push({ name: "gemini", model: env.GEMINI_MODEL || DEFAULT_MODELS.gemini });
  if (env.GROQ_API_KEY) result.push({ name: "groq", model: env.GROQ_MODEL || DEFAULT_MODELS.groq });
  if (env.AI && typeof env.AI.run === "function") result.push({ name: "cloudflare", model: env.CLOUDFLARE_AI_MODEL || DEFAULT_MODELS.cloudflare });
  if (env.OPENROUTER_API_KEY) result.push({ name: "openrouter", model: env.OPENROUTER_MODEL || DEFAULT_MODELS.openrouter });
  return result;
}
async function callGemini(env, model, image, mime, context, timeout) {
  const payload = await fetchJson("https://generativelanguage.googleapis.com/v1beta/models/" + encodeURIComponent(model) + ":generateContent", {
    method: "POST",
    headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: PROMPT }] },
      contents: [{ role: "user", parts: [{ text: context }, { inlineData: { mimeType: mime, data: image } }] }],
      generationConfig: { responseMimeType: "application/json", thinkingConfig: { thinkingLevel: "LOW" }, maxOutputTokens: 2048 },
    }),
  }, "gemini", timeout);
  return parseJsonText(extractModelText(payload));
}
async function callCompatible(env, provider, model, image, mime, context, timeout) {
  const groq = provider === "groq";
  const headers = { "content-type": "application/json", authorization: "Bearer " + (groq ? env.GROQ_API_KEY : env.OPENROUTER_API_KEY) };
  if (!groq) { headers["HTTP-Referer"] = "https://meu-jardim-ai.app"; headers["X-Title"] = "Meu Jardim AI"; }
  const payload = await fetchJson(groq ? "https://api.groq.com/openai/v1/chat/completions" : "https://openrouter.ai/api/v1/chat/completions", {
    method: "POST", headers,
    body: JSON.stringify({
      model, temperature: 0.1, max_tokens: 2048, response_format: { type: "json_object" },
      messages: [
        { role: "system", content: PROMPT },
        { role: "user", content: [{ type: "text", text: context }, { type: "image_url", image_url: { url: "data:" + mime + ";base64," + image } }] },
      ],
    }),
  }, provider, timeout);
  return parseJsonText(extractCompatibleText(payload));
}
async function callCloudflare(env, model, image, context, timeout) {
  let timer;
  try {
    const result = await Promise.race([
      env.AI.run(model, { messages: [
        { role: "system", content: PROMPT },
        { role: "user", content: [{ type: "text", text: context }, { type: "image", image: imageBytes(image) }] },
      ] }),
      new Promise((_, reject) => { timer = setTimeout(() => reject(new Error("Cloudflare AI excedeu o tempo limite.")), timeout); }),
    ]);
    return parseJsonText(extractCompatibleText(result));
  } catch (error) {
    error.provider = "cloudflare"; error.status = error.status || 503; error.code = error.code || "AI_RUN_FAILED"; throw error;
  } finally { clearTimeout(timer); }
}
async function analyze(env, image, mime, context) {
  const providers = configuredProviders(env);
  if (!providers.length) {
    const error = new Error("Nenhum provedor de IA está configurado.");
    error.code = "NO_AI_PROVIDER"; error.attempts = []; throw error;
  }
  const started = Date.now(), attempts = [];
  for (const provider of providers) {
    const key = providerKey(provider), coolingUntil = providerCooldowns.get(key) || 0;
    if (coolingUntil > Date.now()) {
      attempts.push({ provider: provider.name, status: 503, code: "CIRCUIT_OPEN", retryAfterSeconds: Math.ceil((coolingUntil - Date.now()) / 1000) });
      continue;
    }
    if (coolingUntil) providerCooldowns.delete(key);
    const remaining = TOTAL_TIMEOUT_MS - (Date.now() - started);
    if (remaining < 1200) break;
    const timeout = Math.min(PROVIDER_TIMEOUT_MS, remaining);
    try {
      let data;
      if (provider.name === "gemini") data = await callGemini(env, provider.model, image, mime, context, timeout);
      else if (provider.name === "groq" || provider.name === "openrouter") data = await callCompatible(env, provider.name, provider.model, image, mime, context, timeout);
      else data = await callCloudflare(env, provider.model, image, context, timeout);
      const normalized = normalizeAnalysis(data);
      providerCooldowns.delete(key);
      console.log("Plant AI success", JSON.stringify({ provider: provider.name, model: provider.model, fallbackCount: attempts.length }));
      return { data: normalized, provider: provider.name, model: provider.model, attempts };
    } catch (error) {
      const cooldown = cooldownFor(error);
      if (cooldown) providerCooldowns.set(key, Date.now() + cooldown);
      attempts.push({ provider: provider.name, status: Number.isInteger(error.status) ? error.status : 503, code: String(error.code || "PROVIDER_ERROR").slice(0, 80), ...(cooldown ? { retryAfterSeconds: Math.ceil(cooldown / 1000) } : {}) });
      console.warn("Plant AI provider failed", JSON.stringify({ ...attempts[attempts.length - 1], diagnostic: safeDiagnosticMessage(error) }));
    }
  }
  const error = new Error("Todos os provedores de IA configurados estão indisponíveis ou atingiram seus limites. Aguarde e tente novamente.");
  error.code = "AI_PROVIDERS_EXHAUSTED"; error.attempts = attempts; throw error;
}
export default {
  async fetch(request, env) {
    const origin = request.headers.get("origin") || "*", path = new URL(request.url).pathname;
    if (request.method === "OPTIONS") return json({}, 204, origin);
    if (request.method === "GET" && path === "/health") {
      const providers = configuredProviders(env).map((item) => ({ name: item.name, model: item.model, cooldownSeconds: Math.max(0, Math.ceil(((providerCooldowns.get(providerKey(item)) || 0) - Date.now()) / 1000)) }));
      return json({ status: "ok", service: "meu-jardim-ai", ai: providers.length > 0, providers }, 200, origin);
    }
    if (request.method !== "POST" || path !== "/v1/analyze-plant") return json({ error: { code: "NOT_FOUND", message: "Endpoint não encontrado." } }, 404, origin);
    let body;
    try { body = await request.json(); } catch { return json({ error: { code: "INVALID_JSON", message: "Requisição inválida." } }, 400, origin); }
    const image = body && body.imageBase64, mime = body && body.mimeType;
    if (typeof image !== "string" || !image || image.length > Math.ceil(MAX_IMAGE_BYTES * 4 / 3) + 8) return json({ error: { code: "INVALID_IMAGE", message: "A imagem está vazia ou excede 6 MB." } }, 413, origin);
    if (!ALLOWED_MIME_TYPES.has(mime)) return json({ error: { code: "UNSUPPORTED_IMAGE", message: "Use JPG, PNG ou WebP." } }, 415, origin);
    if (!/^[A-Za-z0-9+/]+={0,2}$/.test(image) || image.length % 4 !== 0) return json({ error: { code: "INVALID_IMAGE", message: "A imagem enviada está inválida ou incompleta." } }, 400, origin);
    try {
      const result = await analyze(env, image, mime, contextFor(body));
      return json({ data: result.data, provider: result.provider, model: result.model, fallbackUsed: result.attempts.length > 0, providerAttempts: result.attempts }, 200, origin);
    } catch (error) {
      const attempts = Array.isArray(error.attempts) ? error.attempts : [];
      console.error("Plant AI exhausted", JSON.stringify({ code: error.code || "INTERNAL_ERROR", attempts }));
      return json({ error: { code: error.code || "INTERNAL_ERROR", message: error.message || "Não foi possível concluir a análise.", providerAttempts: attempts } }, 503, origin);
    }
  },
};
