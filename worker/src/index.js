const MAX_IMAGE_BYTES = 6 * 1024 * 1024;
const ALLOWED_MIME_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const MODEL = "gemini-3.8-flash";
const PROMPT = `Você é um assistente de horticultura. Analise a fotografia e o contexto.
Retorne somente JSON válido com as chaves:
{
 "commonName":"nome popular provável ou Não identificada",
 "scientificName":"nome científico provável ou Não identificada",
 "identificationConfidence":0,
 "healthScore":0,
 "observedSigns":["sinais realmente visíveis"],
 "possibleIssues":["hipóteses, sem afirmar doença sem evidência"],
 "careRecommendations":["ações prudentes e específicas"],
 "uncertainty":"limitações e o que verificar presencialmente"
}
Confiança e saúde são inteiros de 0 a 100. Não invente sintomas. Diferencie sinais observados de hipóteses. Se não for possível identificar, use confiança 0. Não recomende pesticidas, doses químicas ou adubação específica sem evidências suficientes. Não substitui avaliação de profissional.
Contexto: `;

function json(data, status = 200, origin = "*") {
  return new Response(status === 204 ? null : JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "access-control-allow-origin": origin,
      "access-control-allow-methods": "POST, OPTIONS, GET",
      "access-control-allow-headers": "content-type",
      "vary": "Origin",
    },
  });
}

function clampScore(value) {
  const number = Number(value);
  return Number.isFinite(number) ? Math.max(0, Math.min(100, Math.round(number))) : 0;
}

function cleanList(value) {
  return Array.isArray(value)
    ? value.filter((item) => typeof item === "string").slice(0, 8).map((item) => item.slice(0, 500))
    : [];
}

export function normalizeAnalysis(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) throw new Error("Resposta da IA inválida.");
  return {
    commonName: typeof value.commonName === "string" ? value.commonName.slice(0, 160) : "Não identificada",
    scientificName: typeof value.scientificName === "string" ? value.scientificName.slice(0, 160) : "Não identificada",
    identificationConfidence: clampScore(value.identificationConfidence),
    healthScore: clampScore(value.healthScore),
    observedSigns: cleanList(value.observedSigns),
    possibleIssues: cleanList(value.possibleIssues),
    careRecommendations: cleanList(value.careRecommendations),
    uncertainty: typeof value.uncertainty === "string" ? value.uncertainty.slice(0, 1200) : "A análise visual possui limitações.",
  };
}

export function extractModelText(payload) {
  const parts = payload?.candidates?.[0]?.content?.parts;
  if (!Array.isArray(parts)) throw new Error("A IA não retornou conteúdo.");
  const text = parts.map((part) => part?.text ?? "").join("").trim();
  if (!text) throw new Error("A IA retornou uma resposta vazia.");
  return text.replace(/^\x60{3}(?:json)?\s*/i, "").replace(/\s*\x60{3}$/i, "").trim();
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get("origin") || "*";
    if (request.method === "OPTIONS") return json({}, 204, origin);
    if (request.method === "GET" && new URL(request.url).pathname === "/health") {
      return json({ status: "ok", service: "meu-jardim-ai", ai: Boolean(env.GEMINI_API_KEY) }, 200, origin);
    }
    if (request.method !== "POST" || new URL(request.url).pathname !== "/v1/analyze-plant") {
      return json({ error: { code: "NOT_FOUND", message: "Endpoint não encontrado." } }, 404, origin);
    }
    if (!env.GEMINI_API_KEY) return json({ error: { code: "SERVER_NOT_CONFIGURED", message: "O serviço de IA ainda não foi configurado." } }, 503, origin);

    let body;
    try { body = await request.json(); } catch { return json({ error: { code: "INVALID_JSON", message: "Requisição inválida." } }, 400, origin); }
    const { imageBase64, mimeType, knownName, scientificName, environment, lastWatering, observations } = body ?? {};
    if (typeof imageBase64 !== "string" || !imageBase64 || imageBase64.length > Math.ceil(MAX_IMAGE_BYTES * 4 / 3) + 8) {
      return json({ error: { code: "INVALID_IMAGE", message: "A imagem está vazia ou excede 6 MB. Escolha uma foto menor." } }, 413, origin);
    }
    if (!ALLOWED_MIME_TYPES.has(mimeType)) return json({ error: { code: "UNSUPPORTED_IMAGE", message: "Formato não suportado. Use JPG, PNG ou WebP." } }, 415, origin);
    if (!/^[A-Za-z0-9+/]+={0,2}$/.test(imageBase64)) return json({ error: { code: "INVALID_IMAGE", message: "A imagem enviada está corrompida." } }, 400, origin);

    const context = [
      `Nome informado: ${String(knownName || "não informado").slice(0, 160)}`,
      `Nome científico: ${String(scientificName || "não informado").slice(0, 160)}`,
      `Ambiente: ${String(environment || "não informado").slice(0, 120)}`,
      `Última rega: ${String(lastWatering || "não informado").slice(0, 120)}`,
      `Observações: ${String(observations || "não informado").slice(0, 1000)}`,
    ].join("\n");

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 45000);
    try {
      const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`, {
        method: "POST",
        headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: PROMPT }] },
          contents: [{ role: "user", parts: [
            { text: context },
            { inlineData: { mimeType, data: imageBase64 } },
          ] }],
          generationConfig: {
            responseMimeType: "application/json",
            thinkingConfig: { thinkingLevel: "LOW" },
            maxOutputTokens: 2048,
          },
        }),
        signal: controller.signal,
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok) {
        const providerMessage = payload?.error?.message || "";
        if (response.status === 429) return json({ error: { code: "AI_QUOTA", message: "A cota temporária da IA foi atingida. Aguarde e tente novamente." } }, 429, origin);
        if (response.status === 401 || response.status === 403) return json({ error: { code: "AI_AUTH", message: "A chave ou a autorização da IA precisa ser conferida no painel do provedor." } }, 502, origin);
        console.error("Gemini provider error", response.status, providerMessage.slice(0, 300));
        return json({ error: { code: "AI_PROVIDER", message: "A IA está temporariamente indisponível. Tente novamente mais tarde." } }, 502, origin);
      }
      const text = extractModelText(payload);
      let decoded;
      try { decoded = JSON.parse(text); } catch { return json({ error: { code: "AI_INVALID_RESPONSE", message: "A IA retornou uma resposta que não pôde ser interpretada. Tente novamente." } }, 502, origin); }
      return json({ data: normalizeAnalysis(decoded), model: MODEL }, 200, origin);
    } catch (error) {
      if (error?.name === "AbortError") return json({ error: { code: "AI_TIMEOUT", message: "A análise excedeu 45 segundos no servidor. Tente novamente com uma foto mais nítida e menor." } }, 504, origin);
      console.error("Plant analysis request failed", String(error).slice(0, 300));
      return json({ error: { code: "INTERNAL_ERROR", message: "Não foi possível concluir a análise. Tente novamente." } }, 500, origin);
    } finally {
      clearTimeout(timeout);
    }
  },
};
