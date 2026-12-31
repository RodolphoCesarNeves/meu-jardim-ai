# Meu Jardim AI

Aplicativo Android desenvolvido em Flutter para cadastro, organização e acompanhamento de plantas, rotinas de cuidado, fotografias e análises visuais assistidas por inteligência artificial.

- **Plataforma:** Android (Flutter/Dart)
- **Application ID:** `com.rodolpho.meujardimai`
- **Versão declarada:** `0.6.0+6`
- **Persistência principal:** armazenamento local com `shared_preferences`
- **Serviço de análise:** Cloudflare Worker
- **Repositório:** https://github.com/RodolphoCesarNeves/meu-jardim-ai

> A análise por IA é uma orientação baseada na fotografia e no contexto informado. Não substitui avaliação de agrônomo, engenheiro-agrônomo, botânico ou outro profissional habilitado.

## 1. Visão geral do aplicativo

A navegação principal é organizada em quatro áreas:

| Área | Responsabilidade |
|---|---|
| **Painel** | Visão resumida do jardim, saúde média, plantas que precisam de atenção, frutíferas, cuidados atrasados e cuidados previstos para hoje, além de acesso rápido às plantas. |
| **Plantas** | Lista de plantas cadastradas e acesso aos respectivos detalhes. |
| **Lembretes** | Cronograma de cuidados, estado das tarefas e conclusão/reabertura. |
| **Configurações** | Perfil local, preferências de lembretes, backup/restauração e informações do aplicativo. |

O painel também apresenta a seção **Visão geral do jardim**, calculada a partir das plantas ativas carregadas no dispositivo. Ela exibe a quantidade de plantas, a média aritmética dos indicadores de saúde (arredondada para inteiro), quantas plantas precisam de atenção (saúde abaixo de 70% ou pelo menos um cuidado atrasado) e quantas são frutíferas. Quando há tarefas vencidas, o painel informa a quantidade total de cuidados atrasados. Esses indicadores são derivados dos dados locais e não representam uma avaliação agronômica independente.

O botão de ação central abre o fluxo de inclusão de uma planta.

### Fluxo de cadastro e análise

1. O usuário abre **Adicionar planta**.
2. Pode tirar uma fotografia com a câmera ou escolher uma imagem da galeria.
3. Pode solicitar **Identificar com Gemini**. A tela de diagnóstico envia a imagem e o contexto opcional ao serviço de análise configurado.
4. O resultado retorna com nome popular, nome científico, confiança de identificação, pontuação de saúde, sinais observados, possíveis problemas, recomendações e incerteza.
5. O resultado pode preencher os campos de identificação e ser anexado ao cadastro.
6. O usuário complementa os dados da planta: localização, ambiente, método de cultivo, tamanho e tipo de vaso e substratos.
7. Ao salvar, a fotografia é copiada para o diretório privado de documentos do aplicativo, a planta é persistida localmente e o diagnóstico é incluído no histórico.
8. Quando existem recomendações da IA, elas são convertidas em tarefas iniciais de cuidado pontuais. A frequência e o planejamento devem ser ajustados conforme a necessidade real da planta.

A análise é opcional: também é possível cadastrar uma planta sem executar a IA.

### Fluxo de cuidados

Cada planta pode possuir tarefas com identificador, título, intervalo em dias, próxima data, data planejada de início, observações, estado de conclusão e indicação de recorrência.

- Uma tarefa não concluída cuja data já passou é considerada **atrasada**.
- Uma tarefa cuja data é o dia atual aparece como **prevista para hoje**.
- Ao concluir uma tarefa recorrente, o aplicativo registra a data de conclusão e calcula a próxima ocorrência a partir dela, usando o intervalo configurado.
- Ao reabrir/desmarcar uma tarefa, o aplicativo restaura a data anterior quando disponível e limpa os metadados de conclusão.
- Tarefas pontuais não avançam automaticamente para uma nova ocorrência.
- O painel consolida as quantidades de tarefas atrasadas e previstas para hoje a partir das tarefas das plantas.

O cronograma pode ser acompanhado pela área **Lembretes** e pelo detalhe de cada planta.

## 2. Arquitetura da aplicação Flutter

O código segue uma separação por funcionalidades (*feature-first*), com camadas de apresentação, domínio e dados dentro dos módulos que precisam delas.

```text
lib/
├── main.dart
├── app/
│   └── app.dart
├── core/
│   └── theme/
│       └── app_theme.dart
└── features/
    ├── dashboard/
    │   └── presentation/
    │       ├── home_shell.dart
    │       ├── add_plant_page.dart
    │       ├── edit_plant_page.dart
    │       ├── plant_detail_page.dart
    │       ├── settings_page.dart
    │       └── backup_page.dart
    ├── plants/
    │   ├── domain/
    │   │   └── plant.dart
    │   └── data/
    │       ├── plant_store.dart
    │       ├── plant_providers.dart
    │       ├── plant_photo_storage.dart
    │       └── demo_plants.dart
    ├── diagnosis/
    │   ├── domain/
    │   │   ├── plant_analysis.dart
    │   │   └── diagnosis_result.dart
    │   ├── data/
    │   │   ├── gemini_plant_analyzer.dart
    │   │   └── plant_analysis_history.dart
    │   └── presentation/
    │       └── diagnosis_page.dart
    └── reminders/
        └── presentation/
            └── reminders_page.dart
```

### Responsabilidade das camadas

- **Apresentação:** telas, navegação, formulários e interação com o usuário.
- **Domínio:** entidades e regras do negócio, principalmente `Plant`, `PlantCareTask` e `PlantAnalysis`.
- **Dados:** persistência, serialização JSON, armazenamento das fotografias e comunicação HTTP com a API de análise.
- **Core:** tema visual compartilhado.
- **App:** composição do `MaterialApp`, tema e tela inicial.

### Estado e persistência local

O estado de plantas é disponibilizado por Riverpod através de `plantStoreProvider`, que expõe um `PlantStore` baseado em `ChangeNotifier`. O store carrega os registros, mantém a lista em memória, notifica a interface após alterações e persiste os dados.

O armazenamento atual utiliza `SharedPreferences`:

| Chave/prefixo | Conteúdo |
|---|---|
| `meu_jardim_ai.plants.v1` | Lista de plantas serializada em JSON, incluindo tarefas e metadados. |
| `meu_jardim_ai.deleted_plants.v1` | IDs de plantas removidas (*tombstones*), preservados para o fluxo de dados/backup. |
| `plant_analysis_history.<plantId>` | Histórico de análises de cada planta, limitado às 30 entradas mais recentes. |
| `meu_jardim_ai.profile.*` | Nome e e-mail do perfil local. |
| `meu_jardim_ai.notifications.*` | Preferências locais de apresentação dos lembretes. |

O modelo de planta inclui ambiente (interno/externo), método de cultivo (solo, hidroponia ou semi-hidroponia), tamanho e tipo de vaso, substratos, fotografia principal, galeria, data de criação e tarefas de cuidado.

As fotografias são copiadas para o diretório privado do aplicativo em `plant_photos/`; o registro guarda os caminhos locais dos arquivos.

**Limites atuais da persistência:** os dados ficam no dispositivo. Não há banco remoto, conta de usuário, sincronização automática entre aparelhos ou sincronização automática com Google Drive nesta versão. A remoção do aplicativo ou a limpeza de seus dados pode apagar os registros e fotografias locais; mantenha cópias de backup.

## 3. Arquitetura do serviço de IA

A aplicação Android não deve conter chaves de provedores. O fluxo de análise é:

```mermaid
flowchart TD
    A[Usuário escolhe ou captura foto] --> B[Tela de diagnóstico Flutter]
    B --> C[GeminiPlantAnalyzer]
    C --> D[POST /v1/analyze-plant]
    D --> E[Cloudflare Worker]
    E --> F{Provedores configurados}
    F --> G[Gemini API]
    G -->|falha / limite / indisponível| H[Groq Vision]
    H -->|falha / limite / indisponível| I[Cloudflare Workers AI]
    I -->|falha / limite / indisponível| J[OpenRouter Free Router]
    G -->|sucesso| K[Normalização e validação JSON]
    H -->|sucesso| K
    I -->|sucesso| K
    J -->|sucesso| K
    K --> L[Resposta padronizada]
    L --> M[Flutter apresenta resultado]
    M --> N[Cadastro e histórico local, se usuário salvar]
```

A ordem de tentativa é dinâmica: somente provedores com credenciais ou binding configurados entram na cadeia.

| Ordem | Provedor | Modelo padrão configurado |
|---|---|---|
| 1 | Gemini Developer API | `gemini-3.8-flash` |
| 2 | Groq Vision | `qwen/qwen3.8-27b` |
| 3 | Cloudflare Workers AI | `@cf/qwen/qwen3.8-27b` |
| 4 | OpenRouter | `openrouter/free` |

Os nomes dos modelos podem ser substituídos pelas variáveis de ambiente correspondentes no Worker. A disponibilidade, compatibilidade com imagens, limites e custos dependem de cada fornecedor e da conta utilizada. O fallback não representa capacidade ilimitada nem garante que todos os provedores estejam disponíveis.

### Contrato HTTP

**Verificação de serviço**

`GET /health`

Retorna o estado do serviço e a relação de provedores efetivamente configurados, com nome, modelo e cooldown restante. Não retorna credenciais.

**Análise de planta**

`POST /v1/analyze-plant`

Corpo JSON:

```json
{
  "imageBase64": "<imagem em Base64>",
  "mimeType": "image/jpeg",
  "knownName": "Nome informado, se houver",
  "scientificName": "Nome científico, se houver",
  "environment": "Ambiente, se informado",
  "lastWatering": "Última rega, se informada",
  "observations": "Observações opcionais"
}
```

Tipos de imagem aceitos: JPEG, PNG e WebP. O tamanho máximo da imagem é 6 MB.

A resposta de sucesso contém:

- `data`: objeto normalizado com `commonName`, `scientificName`, `identificationConfidence`, `healthScore`, `observedSigns`, `possibleIssues`, `careRecommendations` e `uncertainty`.
- `provider` e `model`: provedor/modelo que respondeu.
- `fallbackUsed`: indica se houve tentativa anterior malsucedida.
- `providerAttempts`: metadados resumidos das tentativas anteriores.

### Resiliência, validação e segurança

- Tempo limite por provedor: 11 segundos.
- Limite total da cadeia de análise: 44 segundos.
- O cliente Flutter aguarda até 55 segundos pela resposta.
- Respostas dos modelos são interpretadas, validadas e normalizadas para o mesmo contrato JSON.
- Notas de cooldown/circuit breaker por instância: 60 segundos após erro de quota/HTTP 429, 30 segundos após HTTP 5xx e 15 segundos após falha de rede/timeout.
- Durante o cooldown, o Worker evita chamar novamente aquele provedor e tenta o próximo provedor configurado.
- O cooldown é mantido em memória pela instância do Worker (*best effort*); não é um contador global nem substitui rate limiting.
- O Worker registra metadados técnicos resumidos de sucesso/falha. Não deve registrar imagens, chaves ou observações pessoais.
- A saída orienta os modelos a separar sinais visíveis de hipóteses, declarar incerteza e evitar recomendações químicas sem evidência.

A IA pode errar na identificação ou interpretação visual. Uma fotografia inadequada pode não mostrar partes suficientes da planta para uma conclusão confiável.

## 4. Backup e restauração

A área **Configurações → Backup e restauração** oferece exportação e importação manual de um arquivo JSON.

O backup usa o formato `meu-jardim-ai-backup`, versão de esquema `3`, e inclui:

- Plantas e respectivos dados serializados.
- Fotografias locais existentes, incorporadas ao JSON como Base64 e restauradas no diretório privado do aplicativo.
- Tarefas, datas e estados de conclusão.
- Plantas removidas que ainda estão na lixeira, com seus dados, tarefas, diário e fotografias disponíveis.
- IDs de exclusões permanentes (*tombstones*).
- Histórico de análises de IA.
- Preferências locais de perfil e notificações.

**Exportação:** o aplicativo cria `meu-jardim-ai-backup.json` no diretório temporário e abre o compartilhamento do Android para que o usuário escolha onde guardar o arquivo (por exemplo, Drive, e-mail ou armazenamento).

**Restauração:** o usuário seleciona um arquivo JSON, confirma a operação e o aplicativo valida o formato e a versão antes de substituir os dados locais incluídos no backup.

**Fotografias no backup versão 2 e 3:** imagens existentes são incorporadas ao JSON e restauradas em novos caminhos privados no aparelho de destino. Para limitar uso de memória e tamanho do arquivo, cada imagem pode ter até 8 MB e o total de fotografias até 24 MB. Caminhos antigos sem arquivo correspondente são preservados como referência, mas não podem ser recuperados sem a imagem original. Backups versão 1 continuam aceitos; como não incorporavam imagens, seus caminhos continuam dependentes do dispositivo de origem. A versão 3 também preserva as plantas que estavam na lixeira, permitindo recuperá-las após a restauração. Faça uma exportação antes de restaurar, se precisar preservar o estado atual.

A tela de backup permite vincular um documento JSON importado por meio do seletor de documentos Android e usar **Sincronizar dados** para atualizar esse mesmo documento com os dados locais mais recentes, sem incluir fotografias. O acesso depende da permissão persistente concedida pelo provedor de armazenamento. A referência ao documento permanece salva quando uma tentativa falha; o aplicativo não a remove automaticamente. Se o documento for movido, removido ou o provedor revogar o acesso, a sincronização informa o erro e mantém a referência para nova tentativa. Ao importar outro documento, a referência passa a apontar para o novo arquivo.

## 5. Perfil e notificações

- **Perfil:** nome e e-mail opcionais, armazenados localmente.
- **Lembretes de cuidados:** preferência local que controla a apresentação da área de lembretes.
- **Destacar cuidados atrasados:** preferência local de apresentação de tarefas vencidas.
- **Notificações push:** ainda não implementadas. As preferências atuais não agendam notificações do sistema Android nem enviam mensagens em segundo plano.

## 6. Estrutura do backend

```text
worker/
├── src/
│   └── index.js
├── test/
│   └── index.test.js
├── package.json
└── wrangler.toml
```

- `worker/src/index.js`: rotas HTTP, validação de entrada, seleção de provedores, chamadas multimodais, normalização, fallback e cooldown.
- `worker/test/index.test.js`: testes automatizados do contrato e dos cenários simulados de integração.
- `worker/wrangler.toml`: configuração do Worker e binding `AI` para Workers AI.
- `worker/package.json`: dependências e comando de testes Node.js.

### Configuração e deploy do Worker

Requisitos: Node.js, npm e Wrangler 4, além de uma conta Cloudflare com Workers habilitado.

```bash
cd worker
npm install
npx wrangler login

# Cadastre somente as chaves dos provedores que pretende habilitar:
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put GROQ_API_KEY
npx wrangler secret put OPENROUTER_API_KEY

npm test
npx wrangler deploy
```

A binding Cloudflare Workers AI é declarada em `wrangler.toml`; a conta precisa ter o recurso habilitado. Não execute o comando de secret de um provedor que não pretende utilizar.

Depois do deploy, valide `GET /health`. Cadastre as credenciais somente como **Worker Secrets**. Nunca coloque chaves no código Flutter, no APK, no README, em arquivos versionados ou em mensagens.

### Configuração do endpoint no Android

A URL base do Worker é injetada em tempo de compilação pela constante `PLANT_AI_API_URL`:

```bash
flutter build apk --release --dart-define=PLANT_AI_API_URL=https://SUA-URL.workers.dev
```

O CI usa o secret `PLANT_AI_API_URL` do GitHub Actions para essa configuração. Se estiver ausente ou vazio, o aplicativo informa que o serviço de análise não foi configurado.

## 7. Testes e integração contínua

### Testes locais

Flutter:

```bash
flutter pub get
dart format .
dart format --output=none --set-exit-if-changed .
flutter analyze --no-fatal-infos
flutter test --reporter expanded
```

Worker:

```bash
cd worker
npm test
```

### O que é coberto

- Contrato e serialização dos modelos de domínio.
- Persistência, atualização, remoção, backup e restauração de plantas.
- Validação e interpretação das respostas da API no cliente.
- Testes de widgets para painel, navegação, configurações e backup.
- Worker: normalização do JSON, extração de respostas, CORS, validação de imagem e rotas.
- Worker: prioridade dos provedores, fallback simulado, esgotamento de cotas, cooldown e ausência de exposição de credenciais.

Os testes do Worker simulam respostas HTTP/modelos. Eles não comprovam disponibilidade real dos fornecedores nem consomem cotas de produção.

### GitHub Actions — Android CI

Workflow: `.github/workflows/android-ci.yml`

Dispara em pushes para `main`, `develop`, branches `feature/**`, `feat/**`, `fix/**`, em pull requests para `main` e manualmente.

Etapas principais:

1. Checkout do repositório e configuração do Node.js.
2. Execução dos testes do Cloudflare Worker.
3. Configuração do Flutter stable.
4. Geração do scaffold Android durante o CI (`flutter create --platforms=android .`).
5. Configuração do Android compile SDK 36, permissão de internet e ícone do aplicativo.
6. Instalação das dependências Flutter e ajuste de compatibilidade do `file_picker` no cache do Pub para compile SDK 36.
7. Formatação, verificação de formatação, análise estática e testes Flutter.
8. Configuração de assinatura Release por secrets do GitHub.
9. Geração do APK Release.
10. Publicação do artefato `meu-jardim-ai-release-apk`.

Secrets esperados pelo workflow:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
- `ANDROID_KEYSTORE_FILE`
- `PLANT_AI_API_URL`

O workflow gera e disponibiliza o APK como artefato do Actions; isso não publica automaticamente o aplicativo na Play Store nem executa deploy automático do Worker. A plataforma Android é gerada no pipeline e não está versionada como diretório `android/` neste repositório.

## 8. Dependências principais

| Dependência | Uso |
|---|---|
| `flutter_riverpod` | Injeção/compartilhamento de estado da aplicação. |
| `http` | Comunicação com a API de análise. |
| `image_picker` | Captura e seleção de fotografias. |
| `path_provider` | Diretórios privados e temporários do aplicativo. |
| `shared_preferences` | Persistência local de dados e preferências. |\n| `flutter_local_notifications` | Agendamento de notificações locais de cuidados no Android. |\n| `flutter_timezone` e `timezone` | Resolução do fuso horário local e agendamento por data/hora. |
| `file_picker` | Seleção do arquivo JSON de restauração. |
| `share_plus` | Compartilhamento/exportação do backup. |
| `flutter_test` | Testes de unidade e widgets. |

## 9. Limitações conhecidas e próximos passos técnicos

Limitações confirmadas nesta versão:

- Dados e histórico são locais; não há autenticação ou sincronização multi-dispositivo.
- Backup é manual; a versão 2 inclui fotografias existentes até 8 MB por arquivo e 24 MB no total.
- Preferências de notificações controlam a interface, mas não existem notificações push/agendadas do Android.
- O resultado de IA depende da qualidade da imagem, do contexto, da disponibilidade dos provedores e dos limites/custos das contas configuradas.
- O CI gera APK assinado como artefato; publicação na loja e deploy do Worker são processos separados.

Evoluções possíveis, ainda não consideradas implementadas: banco local estruturado com migrações, sincronização autenticada em nuvem, backup com inclusão das imagens, notificações locais agendadas e telemetria operacional com privacidade.

## 10. Links do projeto

- Repositório: https://github.com/RodolphoCesarNeves/meu-jardim-ai
- Actions: https://github.com/RodolphoCesarNeves/meu-jardim-ai/actions
- Cloudflare Workers: https://developers.cloudflare.com/workers/
- Flutter: https://docs.flutter.dev/
- Gemini API: https://ai.google.dev/gemini-api/docs
- Groq API: https://console.groq.com/docs
- Cloudflare Workers AI: https://developers.cloudflare.com/workers-ai/
- OpenRouter: https://openrouter.ai/docs


## Atualização: ciclo de vida de cuidados e plantas (integrada à main)

A versão 0.4.0+4 integrada à `main` acrescenta ao modelo local:

- Categorias de cuidados (rega, adubação, poda, replantio, pulverização, rotação do vaso, limpeza das folhas, inspeção e outros), detalhamento, recorrência, pausa e adiamento.
- Registro de conclusão no diário da planta, com data e observação inicial.
- Diário com visualização das três atividades mais recentes e acesso ao histórico completo, incluindo edição da data/nota e exclusão de uma entrada.
- Edição do nome comum e da espécie.
- Arquivamento e restauração de plantas sem descartar fotografias, cronograma ou histórico.
- Divisão de planta, criando uma segunda ficha independente com sufixo `2`.

Os campos adicionados são opcionais no JSON, mantendo a leitura de cadastros e backups legados.

**Limitações ainda em evolução:** a sincronização incremental que atualiza o mesmo documento JSON no Drive ainda depende de integração de acesso persistente ao documento Android (Storage Access Framework) e tratamento dos arquivos de foto. A aba Lixeira registra identificadores de exclusão; não armazena uma cópia recuperável da planta. A verificação rápida reutiliza o fluxo de diagnóstico e histórico de IA já existente.


## Atualização: backup portátil com fotografias

A versão 0.5.0+5 evoluiu o formato de backup para o esquema 2:

- Inclui no JSON os bytes das fotografias locais existentes, codificados em Base64.
- Ao restaurar, grava as imagens no diretório privado do aplicativo e atualiza os caminhos nas plantas.
- Reutiliza a mesma imagem restaurada quando ela aparece em mais de um campo do backup.
- Mantém compatibilidade de leitura com backups do esquema 1.
- Valida os dados das imagens antes de substituir o estado local.
- Limites de segurança: 8 MB por imagem e 24 MB de fotografias por backup.

O compartilhamento com Google Drive continua manual, pelo seletor de compartilhamento do Android. A atualização automática do mesmo arquivo no Drive e a sincronização multi-dispositivo ainda não fazem parte desta versão.


## Atualização: lixeira recuperável (0.6.0+6)

- A exclusão de uma planta agora move o registro completo para uma lixeira local, preservando identificação, fotografias, tarefas e diário.
- A planta pode ser restaurada, mantendo seu identificador e histórico.
- A exclusão permanente remove o registro da lixeira e mantém apenas o identificador de exclusão (*tombstone*) para controle de sincronização futura.
- O backup esquema 3 inclui plantas ativas e plantas na lixeira; fotografias disponíveis de ambas são incorporadas ao arquivo portátil.
- Backups dos esquemas 1 e 2 continuam aceitos. Para eles, a lixeira inicia vazia porque os formatos anteriores não armazenavam os registros excluídos.

A área **Plantas → Arquivo e lixeira** apresenta as plantas arquivadas e removidas. Na aba Lixeira, é possível consultar os dados preservados, abrir o detalhe, restaurar uma planta ou solicitar sua exclusão permanente com confirmação. A exclusão permanente não pode ser desfeita.


## Atualização: sincronização de dados e agenda de cuidados (0.7.0+7)

- A importação de backup Android registra a referência persistente do documento selecionado.
- **Sincronizar dados** atualiza o documento importado com os dados atuais do aplicativo, sem copiar imagens ou caminhos locais de fotografias.
- A exportação compartilhada continua disponível e mantém a opção de incluir fotografias existentes.
- A conclusão de um cuidado recorrente registra a data real da aplicação e calcula a próxima ocorrência a partir desse dia.
- O cuidado recorrente permanece marcado como concluído no dia da aplicação e volta a ficar pendente no próximo dia, mantendo a próxima data agendada.
- O cálculo de atraso usa dias do calendário, evitando mostrar zero para uma tarefa vencida desde o dia anterior.

A sincronização compara o horário da última alteração local com o campo exportedAt do arquivo vinculado. Se o aplicativo for mais recente, grava os dados locais no documento; se o documento for mais recente, importa seus dados para o aplicativo; se os horários forem iguais, não altera nenhum lado. A referência ao documento é persistida e só é substituída quando outro arquivo é importado. A sincronização não envia fotos; ao importar dados de um backup data-only, preserva as fotos locais das plantas que já existem no aparelho.


## Ajustes visuais e de estado dos cuidados

- Cuidados pontuais concluídos permanecem visualmente concluídos e são registrados no diário, sem exibir uma data de próxima aplicação.
- Cuidados recorrentes concluídos exibem a próxima aplicação calculada a partir da data real de conclusão e a última aplicação; no dia seguinte, voltam ao estado pendente até o próximo vencimento.
- Cuidados atrasados mantêm destaque vermelho e exibem a quantidade correta de dias de atraso.
- Os cartões de cuidados usam cantos arredondados, ícones por categoria e controles em formato de cápsula para marcar como feito, além de indicadores visuais para concluído e pausado.


### Merge do backup vinculado

- O app registra a última alteração local dos dados e usa exportedAt como referência da versão remota.
- A sincronização é bidirecional por versão mais recente: local → arquivo ou arquivo → local.
- Falhas de acesso não apagam o identificador do documento vinculado.
- Fotografias não são enviadas; em um merge remoto data-only, as imagens locais das plantas existentes são preservadas.
- A referência só muda após uma importação bem-sucedida de outro documento.


## Calendário de frutificação e colheita

O cadastro manual e o cadastro iniciado por identificação de IA permitem marcar se a planta é frutífera. Quando a opção está ativada, o formulário permite selecionar separadamente:

- **Início da frutificação:** meses em que normalmente começa a formação dos frutos.
- **Colheita:** meses em que os frutos costumam estar maduros e prontos para colher.

A análise por IA retorna a classificação e os períodos estimados. Ao cadastrar uma planta identificada pela IA, esses valores preenchem automaticamente o formulário e podem ser revisados antes de salvar. Ao analisar uma planta já cadastrada, os campos são atualizados e permanecem editáveis na tela de edição.

Os dados são persistidos no JSON da planta pelos campos `isFruitBearing` (boolean), `fruitingMonths` e `harvestMonths` (listas de meses de 1 a 12). Os meses são deduplicados, ordenados e valores fora do intervalo são descartados. Plantas e backups antigos que não possuem os campos continuam compatíveis e são interpretados como não frutíferos.

Os períodos retornados pela IA são estimativas gerais: podem variar conforme cultivar, região, altitude e condições de cultivo. Quando a identificação ou a sazonalidade não forem confiáveis, a IA deve evitar inventar meses e retornar listas vazias.


### Visão mensal no painel

O painel principal inclui um resumo do calendário de frutificação e colheita. O usuário pode selecionar qualquer mês do ano e consultar separadamente quais plantas têm início de frutificação previsto e quais têm colheita prevista naquele período. Plantas não frutíferas não aparecem no calendário.


### Acesso ao detalhe pelo calendário

As plantas listadas no calendário mensal do painel são interativas. Ao tocar em uma planta na seção de frutificação ou colheita, o aplicativo abre sua ficha de detalhes, permitindo consultar e gerenciar os cuidados e o histórico.


### Busca e filtros na lista de plantas

A tela **Plantas** oferece busca por nome comum, espécie científica ou local de cultivo. Os filtros rápidos permitem exibir todas as plantas, somente as frutíferas ou aquelas que precisam de atenção (saúde abaixo de 70% ou cuidados atrasados). A busca pode ser combinada com qualquer filtro e pode ser limpa sem perder o filtro selecionado.


### Busca e filtros na agenda de cuidados

A área **Lembretes** permite localizar tarefas pelo nome do cuidado, categoria ou nome da planta. Os filtros rápidos separam todos os cuidados pendentes, os atrasados, os que vencem hoje e os previstos para os próximos sete dias. Os cartões de resumo exibem separadamente as quantidades atrasadas, previstas para hoje e próximas. Tarefas concluídas ou pausadas não entram na agenda ativa.


## Atualização: notificações locais de cuidados (0.8.0+8)

- A tela **Configurações → Notificações** permite ativar/desativar avisos locais, escolher o horário diário e controlar avisos para tarefas atrasadas.
- O aplicativo agenda uma notificação por cuidado ativo, usando identificadores estáveis derivados da planta e da tarefa.
- A agenda é reconstruída quando os dados das plantas mudam e ao iniciar o aplicativo; tarefas concluídas, pausadas e plantas arquivadas não geram alertas.
- O agendamento usa o fuso horário informado pelo sistema operacional e alarmes inexatos para reduzir a necessidade de permissões especiais de alarmes exatos.
- O Android recebe configuração para restaurar notificações após reinicialização do aparelho. A permissão de notificações é solicitada quando o usuário ativa o recurso.
- Os avisos são locais e não dependem de internet nem de notificações push.

**Limitações:** o Android pode atrasar a entrega em função das políticas de economia de bateria. O agendamento é feito neste dispositivo e não sincroniza notificações entre aparelhos. Em dispositivos que negarem a permissão, o usuário precisa habilitá-la nas configurações do Android.
