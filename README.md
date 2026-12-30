# Meu Jardim AI

Aplicativo Flutter Android para cadastro e acompanhamento de plantas, com análise visual multimodal por IA.

Pacote Android: com.rodolpho.meujardimai

## Arquitetura de IA multimodelo

O Cloudflare Worker centraliza as chamadas e mantém as chaves fora do APK. A ordem de preferência é:
1. Gemini Developer API (principal).
2. Groq Vision (Qwen 3.8 27B).
3. Cloudflare Workers AI (Qwen 3.8 27B, binding AI).
4. OpenRouter Free Router (seleciona modelo gratuito compatível com imagem).

O Worker tenta o próximo provedor quando o anterior falha, atinge limite, fica indisponível ou devolve resposta inválida. O contrato JSON permanece padronizado e inclui provedor, modelo, uso de fallback e metadados seguros das tentativas. Imagens, chaves e observações não são registradas nos logs. Após erros de quota (429), servidor (5xx) ou rede/timeout, um circuit breaker temporário evita insistir no provedor durante o período de recuperação. O cooldown é mantido em memória por instância do Worker (best effort; não é um contador global de cotas).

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

Os testes simulam o contrato, validação de imagem, CORS, prioridade Gemini, fallback Gemini para Groq, Cloudflare e OpenRouter, payloads multimodais, esgotamento de cotas, circuit breaker/cooldown e ausência de vazamento de credenciais. São testes automatizados simulados; não substituem chamadas reais com credenciais configuradas.

Para Android:

    flutter pub get
    dart format .
    flutter analyze
    flutter test
    flutter build apk --release --dart-define=PLANT_AI_API_URL=https://SUA-URL

Cadastro, histórico e fotografias permanecem locais ao dispositivo. Sincronização/backup em nuvem não faz parte desta implementação.


## Cotas, custos e uso gratuito (consultado em 18/12/2026)

A cadeia de fallback não torna todos os provedores gratuitos. O comportamento depende das credenciais configuradas:

| Provedor | Modelo multimodal configurado | Condição de uso |
|---|---|---|
| Gemini | `gemini-3.8-flash` | Cota gratuita da Gemini API conforme projeto, modelo e região; limites podem mudar. |
| Groq | `qwen/qwen3.8-27b` | API com cobrança por tokens para este modelo: consulte preço vigente antes de cadastrar `GROQ_API_KEY`. Não trate como provedor gratuito. |
| Cloudflare Workers AI | `@cf/qwen/qwen3.8-27b` | Alocação gratuita publicada de 10.000 Neurons/dia no Workers Free; no plano pago, consumo acima da franquia é cobrado. No plano Free, exceder a alocação pode bloquear novas execuções até o reset. |
| OpenRouter | `openrouter/free` | Roteador gratuito com modelos compatíveis com imagens quando disponíveis. O limite gratuito publicado é 50 requisições/dia e 20/minuto; disponibilidade e modelos variam. |

**Controle de custos:** o Worker só tenta Groq e OpenRouter quando suas respectivas chaves são cadastradas. Ao cadastrar uma chave Groq, você habilita uma API cujo modelo atual tem preço por token. Cloudflare Workers AI é habilitado pela binding `AI`; acompanhe o consumo no painel e confira o plano da conta. Não há garantia de capacidade ilimitada nem de ausência de custos se a conta/provedor estiver em plano pago.

Links oficiais para conferir limites e preços antes de ativar:
- Gemini API: https://ai.google.dev/gemini-api/docs/rate-limits
- Groq Qwen 3.8 27B (visão, preço e limites): https://console.groq.com/docs/model/qwen/qwen3.8-27b
- Cloudflare Workers AI pricing: https://developers.cloudflare.com/workers-ai/platform/pricing/
- OpenRouter Free Router: https://openrouter.ai/docs/guides/routing/routers/free-router
- OpenRouter limits: https://openrouter.ai/docs/api-reference/limits

## Deploy e validação de produção

Após integrar código novo na branch `main`, o GitHub Actions testa o Worker e o Flutter e gera o APK assinado como artefato. Isso não publica automaticamente a nova versão do Worker no Cloudflare.

Para ativar os provedores no ambiente de produção:
1. Atualize o repositório local com `git checkout main` e `git pull origin main`.
2. No diretório `worker`, execute `npm install` e `npm test`.
3. Cadastre somente as chaves que pretende utilizar com `npx wrangler secret put GROQ_API_KEY` e/ou `npx wrangler secret put OPENROUTER_API_KEY`. Nunca cole chaves no chat, no README ou no código.
4. Faça deploy com `npx wrangler deploy`.
5. Consulte `GET /health`: a resposta lista os provedores efetivamente configurados, sem revelar credenciais.
6. Execute análises reais de fotografias e confira os logs sanitizados com `npx wrangler tail`.

Os testes do CI usam respostas simuladas para verificar a ordem e a lógica de fallback. Eles não consomem cotas reais nem provam que uma chave, uma conta ou o serviço externo está liberado. É necessário realizar uma validação de produção com credenciais próprias.

## Histórico desta entrega — PR #12

- Adicionado fallback multimodal Gemini → Groq Vision → Cloudflare Workers AI → OpenRouter Free.
- Mantido um contrato JSON comum para identificação, confiança, saúde, sinais observados, hipóteses, recomendações e incertezas.
- Incluída validação/normalização das respostas e metadados técnicos sem chaves, imagens ou observações pessoais nos logs.
- Adicionados testes simulados de prioridade, fallback, cota esgotada, imagem inválida e não exposição de segredos.
- PR: https://github.com/RodolphoCesarNeves/meu-jardim-ai/pull/12
- Merge commit: `58f97af33239b7c1ad2cf4cd62f5b918ed5769cd`
- CI e APK assinado: https://github.com/RodolphoCesarNeves/meu-jardim-ai/actions/runs/50334469516


## Circuit breaker e diagnóstico de disponibilidade

O Worker aplica cooldown temporário por provedor/modelo dentro de cada instância:
- HTTP 429 / quota: 60 segundos.
- HTTP 5xx: 30 segundos.
- Timeout ou falha de rede: 15 segundos.
- Resposta bem-sucedida: limpa o cooldown daquele provedor.

A rota `GET /health` inclui `cooldownSeconds` para cada provedor configurado. Esse mecanismo reduz chamadas repetidas a provedores que acabaram de falhar, mas a memória é local à instância e pode ser reiniciada ou variar entre regiões; portanto não substitui rate limiting, métricas globais nem os limites oficiais dos fornecedores.

O OpenRouter Free Router declara filtrar modelos que atendem aos recursos necessários, incluindo compreensão de imagens. Consulte:
- https://openrouter.ai/openrouter/free
- https://openrouter.ai/docs/guides/routing/routers/free-router
- https://console.groq.com/docs/vision
- https://developers.cloudflare.com/workers-ai/models/qwen3.8-27b/


## Calendário de frutificação e colheita

O cadastro e a edição de plantas permitem marcar se a espécie é frutífera. Quando ativado, o formulário apresenta seletores de mês (janeiro a dezembro) para:
- **Início da frutificação:** meses em que normalmente começa a formação dos frutos.
- **Colheita:** meses em que os frutos costumam estar maduros e prontos.

A análise por IA também retorna essa classificação e os meses estimados a partir da espécie identificada. Os valores são preenchidos automaticamente no cadastro ou na análise de uma planta existente e podem ser ajustados manualmente na edição. A estimativa da IA deve ser conferida conforme a variedade e o clima local.

Os meses são persistidos como números de 1 a 12 nos campos `fruitingMonths` e `harvestMonths`, junto de `isFruitBearing`. Registros e backups antigos continuam compatíveis: plantas sem esses campos são carregadas como não frutíferas.
