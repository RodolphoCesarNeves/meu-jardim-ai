# Meu Jardim AI 🌿

Aplicativo Flutter Android para cadastro e acompanhamento de plantas, com base preparada para diagnóstico assistido por IA.

**Identificador Android/Firebase:** `com.rodolpho.meujardimai`  
**Projeto Firebase:** `meu-jardim-ai`

## Estado atual (v0.2.0)
**Implementado nesta versão**
- Dashboard e navegação inferior.
- Lista de plantas com dados iniciais demonstrativos.
- Cadastro manual com validação de nome.
- Persistência local dos registros em SharedPreferences (JSON versionado por chave).
- Operações de adicionar, editar e excluir plantas.
- Metadados de cultivo: ambiente, método, tamanho/tipo de vaso, substratos, foto local e data de cadastro.
- Integração de análise visual com Gemini via Firebase AI Logic, condicionada à configuração do projeto Firebase.
- App Check no Android (Play Integrity em release e provider debug durante desenvolvimento).
- Histórico local de até 30 análises por planta, com saúde visual estimada e alertas de incerteza.
- Checklist de observação e captura/seleção de imagem.
- Testes unitários de serialização, persistência, CRUD e widget inicial.
- Workflow de CI para formatação, análise, testes e APK release.

## Limitações conhecidas
- A lista inicial é composta por dados de demonstração. O cadastro novo é salvo localmente no dispositivo.
- SharedPreferences atende ao MVP; antes de grandes volumes, histórico complexo ou sincronização multi-dispositivo, migrar para SQLite/Drift com migrações.
- Foto é armazenada como caminho local; não há backup ou sincronização de arquivo.
- A análise Gemini só funciona depois de configurar o projeto Firebase, habilitar Firebase AI Logic e cadastrar App Check. A pontuação de saúde é estimativa visual, não diagnóstico fitossanitário.
- Lembretes ainda são estáticos; agendamento e notificações locais não estão implementados.
- Cadastro por câmera/galeria abre o fluxo de observação, mas não cria automaticamente uma planta por IA.

## Arquitetura
Feature-first:
```
lib/
  app/                         composição da aplicação
  core/theme/                  tema e design tokens
  features/
    dashboard/presentation/     painel, detalhes e formulários
    plants/domain/              entidade Plant e serialização
    plants/data/                dados iniciais, store e providers
    diagnosis/presentation/     observação fotográfica
    diagnosis/domain/            contrato de resultado futuro
    reminders/presentation/     tela inicial de lembretes
test/                           testes unitários e widget
```

- Presentation: telas e componentes Flutter.
- Domain: entidade e contrato de domínio.
- Data: armazenamento local, fonte demonstrativa e providers Riverpod.
- Persistência: SharedPreferences com serialização JSON; falhas de leitura são reportadas e os dados iniciais são exibidos como fallback.
- Navegação: Navigator (go_router poderá ser introduzido quando houver mais rotas).

## Segurança e IA
Não embutir segredos ou chaves de provedores no APK. A integração de IA deve passar por backend autenticado, com consentimento explícito para envio de fotos, validação de MIME/tamanho, rate limit e política de retenção. O retorno deve incluir confiança, hipóteses alternativas, severidade e limitações. IA deve apoiar triagem, não substituir agrônomo/botânico.

## Configuração Firebase AI Logic + Gemini

1. Crie um projeto no [Firebase Console](https://console.firebase.google.com/) e registre o aplicativo Android com o applicationId gerado pelo Flutter.
2. Em **AI Services > AI Logic**, inicie a configuração e escolha Gemini Developer API. Habilite o serviço Firebase AI Logic.
3. Em **App Check**, registre o app Android. Use o provider Debug somente no desenvolvimento; em release, configure Play Integrity e aplique enforcement depois de validar as métricas.
4. Copie os valores da configuração Android do Firebase para os secrets do repositório GitHub:
   - `FIREBASE_API_KEY`
   - `FIREBASE_APP_ID`
   - `FIREBASE_MESSAGING_SENDER_ID`
   - `FIREBASE_PROJECT_ID`
   - `FIREBASE_STORAGE_BUCKET` (opcional)
5. Execute o workflow Android CI novamente. Os valores são injetados com `--dart-define`; não versionar `google-services.json`, chaves Gemini nem arquivos com credenciais.
6. No build local, forneça os mesmos `--dart-define`. Sem esses valores, o aplicativo inicia normalmente, mas a análise Gemini informa que o Firebase ainda não está configurado.

A tela envia a fotografia selecionada ao Gemini após ação explícita do usuário. A imagem tem limite de 15 MB e o retorno é tratado como JSON. O histórico local mantém até 30 avaliações por planta. O resultado inclui confiança, sinais observados, hipóteses e incertezas; a pontuação de saúde é apenas uma estimativa visual, não um diagnóstico. Não aplicar fertilizantes ou pesticidas automaticamente com base apenas na resposta da IA.

Documentação oficial: [Firebase AI Logic](https://firebase.google.com/docs/ai-logic) e [análise de imagens](https://firebase.google.com/docs/ai-logic/analyze-images).

## Instalação e execução
Requisitos: Flutter stable, Dart compatível com `pubspec.yaml`, Android SDK e dispositivo/emulador.

```bash
flutter doctor -v
flutter pub get
dart format .
flutter analyze
flutter test
flutter run
```

APK:
```bash
flutter build apk --release
```
Saída: `build/app/outputs/flutter-apk/app-release.apk`.

## CI
O workflow `.github/workflows/android-ci.yml` gera o scaffold Android, instala dependências, formata os fontes, executa análise estática e testes, constrói o APK release e publica o artifact por 14 dias. A compilação não equivale a assinatura de distribuição: keystore de release deve ser fornecida em segredo e nunca versionada.

## Próximas evoluções
1. Migrar persistência para SQLite/Drift e adicionar exportação/backup.
2. Persistir lembretes e tarefas com agendamento de notificações.
3. Conectar backend de IA para identificação e triagem de sintomas.
4. Regras de rega por espécie, clima, vaso, substrato e histórico.
5. Clima e sensores BLE/MQTT após definição do hardware.
6. Testes de integração e acessibilidade em dispositivos reais.

Não versionar chaves, keystores, fotografias privadas ou dados de localização.
