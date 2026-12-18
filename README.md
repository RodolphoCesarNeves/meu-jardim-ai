# Meu Jardim AI

Aplicativo Flutter Android para cadastro e acompanhamento de plantas, com análise visual multimodal por IA.

Pacote Android: com.rodolpho.meujardimai

## Arquitetura de IA multimodelo

O Cloudflare Worker centraliza as chamadas e mantém as chaves fora do APK. A ordem de preferência é:
1. Gemini Developer API (principal).
2. Groq Vision (Qwen 3.8 27B).
3. Cloudflare Workers AI (Qwen 3.8 27B, binding AI).
4. OpenRouter Free Router (seleciona modelo gratuito compatível com imagem).

O Worker tenta o próximo provedor quando o anterior falha, atinge limite, fica indisponível ou devolve resposta inválida. O contrato JSON permanece padronizado e inclui provedor, modelo, uso de fallback e metadados seguros das tentativas. Imagens, chaves e observações não são registradas nos logs.

Planos gratuitos têm limites independentes e variáveis. O fallback reduz indisponibilidade, mas não cria capacidade ilimitada nem garante disponibilidade contínua.

## Configuração dos provedores

Configure no Cloudflare Worker as credenciais que você possui. Gemini permanece como principal; os demais são opcionais.

    cd worker
    npm install
    npx wrangler login
    npx wrangler secret put GEMINI_API_KEY
    npx wrangler secret put GROQ_API_KEY
    npx wrangler secret put OPENROUTER_API_KEY
    npm test
    npx wrangler deploy

Se não tiver uma chave de algum provedor, não execute o comando correspondente. A binding Cloudflare Workers AI é declarada em wrangler.toml e não exige chave externa, mas a conta precisa ter Workers AI habilitado.

- Gemini: https://aistudio.google.com/app/apikey
- Groq: https://console.groq.com/keys
- OpenRouter: https://openrouter.ai/keys
- Cloudflare Workers AI: https://developers.cloudflare.com/workers-ai/

GET /health lista nomes e modelos configurados, nunca credenciais. Após adicionar secrets, faça novo deploy.

## Endpoint

POST /v1/analyze-plant

Entrada:
- imageBase64: imagem Base64.
- mimeType: image/jpeg, image/png ou image/webp.
- contexto opcional: knownName, scientificName, environment, lastWatering, observations.

A resposta inclui data com identificação, confiança, saúde, sinais observados, hipóteses, recomendações e incerteza; também provider, model, fallbackUsed e providerAttempts.

## Qualidade e segurança

Os modelos recebem instruções para separar sinais visíveis de hipóteses, declarar incerteza, não inventar sintomas e não prescrever pesticidas/doses químicas sem evidência. A saída é validada e normalizada no servidor. A avaliação é triagem visual, não substitui profissional habilitado.

Cadastre cada chave como Cloudflare Worker Secret; nunca no APK ou no repositório. Configure rate limiting e monitore abuso. CORS não é autenticação. Considere as políticas de privacidade e retenção de cada provedor antes de distribuir amplamente.

## Testes

    cd worker
    npm test

Os testes simulam o contrato, validação de imagem, CORS, prioridade Gemini, fallback Gemini para Groq, Cloudflare e OpenRouter, esgotamento de cotas e ausência de vazamento de credenciais. São testes automatizados simulados; não substituem chamadas reais com credenciais configuradas.

Para Android:

    flutter pub get
    dart format .
    flutter analyze
    flutter test
    flutter build apk --release --dart-define=PLANT_AI_API_URL=https://SUA-URL

Cadastro, histórico e fotografias permanecem locais ao dispositivo. Sincronização/backup em nuvem não faz parte desta implementação.
