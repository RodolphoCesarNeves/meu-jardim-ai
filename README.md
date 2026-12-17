# Meu Jardim AI 🌿

Aplicativo Flutter Android para cadastro e acompanhamento de plantas, com análise visual multimodal por IA.

**Pacote Android:** `com.rodolpho.meujardimai`

## Arquitetura

- **Android:** Flutter, Riverpod e armazenamento local atual.
- **API de análise:** Cloudflare Worker (projeto em `worker/`).
- **IA:** Gemini Developer API, chamada exclusivamente pelo Worker.
- **Segredos:** a chave Gemini fica no secret `GEMINI_API_KEY` do Cloudflare. Nunca é incluída no APK ou no repositório.
- **Distribuição:** APK release assinado e GitHub Actions / GitHub Releases.

O aplicativo não inicializa Firebase para executar análise. Firebase AI Logic, App Check e Play Integrity não fazem parte do caminho da análise de plantas.

## Configuração da API (uma única vez)

1. Crie uma chave no Google AI Studio: https://aistudio.google.com/app/apikey
2. Crie uma conta Cloudflare: https://dash.cloudflare.com/ e abra Workers & Pages.
3. No computador, instale Node.js 22 ou superior.
4. No terminal, entre na pasta `worker` do repositório e execute:

```bash
npm install
npx wrangler login
npx wrangler secret put GEMINI_API_KEY
npm test
npx wrangler deploy
```

Quando `wrangler secret put` solicitar, cole a chave do Google AI Studio no terminal. Não a envie pelo chat, não a coloque no código e não a salve no GitHub.

5. Copie a URL `https://...` exibida após o deploy. Teste `https://SUA-URL/health`: deve retornar `status: ok` e `ai: true`.
6. No GitHub, abra Settings > Secrets and variables > Actions > New repository secret. Crie `PLANT_AI_API_URL` com a URL base do Worker (sem caminho `/v1/analyze-plant`).
7. Execute novamente o workflow Android CI. O endereço é injetado no APK como configuração pública; não é uma credencial.

O plano gratuito do Workers tem cotas e limites (incluindo 100 mil requisições por dia e 10 ms de CPU por invocação, conforme a documentação vigente). A cota da Gemini API é separada e pode mudar por modelo, região e nível de uso. Gratuito não significa ilimitado. Consulte:
- https://developers.cloudflare.com/workers/platform/limits/
- https://ai.google.dev/gemini-api/docs

## Endpoint

`POST /v1/analyze-plant`

JSON de entrada:
- `imageBase64`: imagem Base64.
- `mimeType`: `image/jpeg`, `image/png` ou `image/webp`.
- contexto opcional: `knownName`, `scientificName`, `environment`, `lastWatering`, `observations`.

Resposta:
```json
{
  "data": {
    "commonName": "Jiboia",
    "scientificName": "Epipremnum aureum",
    "identificationConfidence": 90,
    "healthScore": 80,
    "observedSigns": [],
    "possibleIssues": [],
    "careRecommendations": [],
    "uncertainty": "Avaliação visual orientativa."
  },
  "model": "gemini-3.8-flash"
}
```

A API limita imagens a 6 MB, valida MIME/base64, aplica timeout e traduz erros de quota, autenticação e indisponibilidade em mensagens compreensíveis. O Worker não armazena imagens nem respostas. Logs não devem conter imagens, chaves ou conteúdo pessoal.

**Proteção contra abuso:** a chave do provedor não é exposta no app. Antes de distribuir publicamente, configure uma regra de rate limiting no Cloudflare para `/v1/analyze-plant` (por IP), monitore o uso e mantenha alertas/limites de consumo no Google AI Studio. Um endpoint público de app móvel não consegue guardar um segredo compartilhado com segurança absoluta; CORS não é autenticação.

## Análise responsável

A IA deve separar sinais observados de hipóteses, informar confiança e incerteza, não inventar sintomas e não prescrever pesticidas, doses químicas ou fertilizantes específicos sem evidência suficiente. O resultado é triagem visual, não diagnóstico fitossanitário nem substituto de profissional.

## Estado funcional

- Dashboard, cadastro, edição e exclusão de plantas.
- Persistência local em SharedPreferences.
- Fotos locais.
- Análise visual encaminhada pelo Worker.
- Histórico local de até 30 análises por planta.
- Resultado com identificação provável, confiança, sinais, hipóteses, cuidados e incertezas.
- Testes de domínio, armazenamento, widget, cliente HTTP e Worker.

Limitações: dados permanecem locais ao dispositivo; não há sincronização ou backup em nuvem das fotos. A cota gratuita da IA pode ser atingida. Notificações de lembretes e testes em aparelho físico ainda precisam de validação.

## Desenvolvimento e testes

```bash
flutter pub get
dart format .
flutter analyze
flutter test
cd worker
npm test
```

APK local:
```bash
flutter build apk --release --dart-define=PLANT_AI_API_URL=https://SUA-URL
```

O GitHub Actions executa testes do Worker, formatação, análise estática, testes Flutter e build assinado. A assinatura usa GitHub Actions Secrets; nunca versione keystore ou senhas.

## Segurança

Não versionar chaves, keystores, fotografias privadas ou dados de localização. Revogue e substitua imediatamente qualquer chave Gemini que tenha sido exposta.
