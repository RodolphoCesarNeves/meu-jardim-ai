# Meu Jardim AI 🌿

Aplicativo Flutter para gestão de jardins, acompanhamento da saúde vegetal e diagnóstico assistido por IA.

> MVP inicial: a interface e os fluxos demonstrativos são uma base de desenvolvimento. A inferência de IA, persistência entre sessões, clima, sensores e notificações de produção ainda precisam de integrações reais. Resultados de demonstração não são diagnósticos botânicos.

## Funcionalidades da base
- Tema escuro e navegação inferior com Painel, Plantas, Câmera, Lembretes e Configurações.
- Painel com alertas, cards de plantas e atalhos de clima/sensores.
- Cadastro inteligente por câmera/galeria e cadastro manual.
- Fluxo visual de análise, fotografia, marcações e resultados ilustrativos.
- Calibração da última rega e checklist de tratamento demonstrativo.
- Detalhes, perspectiva de recuperação, edição e linha do tempo.
- Formulários para ambiente, cultivo, vaso, substratos e data.

## Arquitetura
Feature-first com separação progressiva de Clean Architecture:

```
lib/
  app/                         composição da aplicação
  core/theme/                  tema e design tokens
  features/
    dashboard/presentation/     painel, detalhes e edição
    plants/domain/              entidade Plant
    plants/data/                dados demonstrativos
    diagnosis/domain/            contrato de diagnóstico
    diagnosis/presentation/     fluxo visual de diagnóstico
    reminders/presentation/     lembretes
test/                           testes automatizados
assets/images/                  ícone
android/                        configuração Android
```

Presentation contém telas; Domain contém entidades e contratos; Data contém fontes e repositórios; Core concentra infraestrutura. Riverpod é usado para injeção de dependências e estado (ProviderScope configurado). A navegação atual usa Navigator; go_router está disponível para evolução. image_picker suporta seleção/captura de imagens.

## IA e segurança
A integração prevista utiliza backend autenticado. Enviar imagem e contexto (ambiente, método, substrato e histórico), retornando espécie provável, confiança, achados com coordenadas normalizadas, severidade, hipóteses alternativas, ações e limitações. Não embutir chaves no APK. Implementar consentimento, validação de MIME/tamanho, rate limit, retenção mínima e logs sem dados pessoais. IA é apoio, não substituto de agrônomo ou botânico.

## Fluxograma
```mermaid
flowchart TD
  A[Painel Meu Jardim] --> B[Plantas]
  A --> C[Lembretes]
  A --> D[Configurações]
  A --> E[Câmera]
  B --> F[Detalhes]
  F --> G[Editar planta]
  E --> H[Capturar ou escolher foto]
  H --> I[Analisando]
  I --> J[Resultado do diagnóstico]
  J --> K[Calibrar rega]
  J --> L[Plano de tratamento]
  L --> M[Concluir etapas / Rediagnosticar]
  M --> I
```

## Requisitos e instalação
- Flutter stable (Dart 3.4+), Android SDK e platform-tools.
- Dispositivo Android ou emulador.

```bash
flutter doctor -v
flutter pub get
dart run flutter_launcher_icons
dart format .
flutter analyze
flutter test
flutter run
```

APK release:
```bash
flutter build apk --release
```
Saída: `build/app/outputs/flutter-apk/app-release.apk`.

## CI
O workflow `.github/workflows/android-ci.yml` instala Flutter, valida formatação, executa análise e testes, constrói APK release e publica o APK como artifact. Pull requests para main também acionam a pipeline.

## Ícone
Origem: `assets/images/app_icon.png`. Gerar recursos Android:
```bash
dart run flutter_launcher_icons
```
Para adaptive icon refinado, preferir foreground PNG transparente separado e testar a safe-zone em launchers distintos.

## Roadmap
1. Persistência SQLite/Drift, migrações e repositórios.
2. CRUD completo de plantas, fotos, planos e tarefas.
3. Backend e modelo de visão multimodal.
4. Regras de rega/adubação por espécie, vaso, clima e histórico.
5. Notificações, clima e sensores BLE/MQTT.
6. Testes de integração, golden tests, acessibilidade e LGPD.

Não versionar chaves, keystores, fotografias privadas ou dados de localização. Definir licença antes da distribuição.
