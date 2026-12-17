# Meu Jardim AI 🌿

Aplicativo Flutter Android para cadastro e acompanhamento de plantas, com base preparada para diagnóstico assistido por IA.

## Estado atual (v0.2.0)
**Implementado nesta versão**
- Dashboard e navegação inferior.
- Lista de plantas com dados iniciais demonstrativos.
- Cadastro manual com validação de nome.
- Persistência local dos registros em SharedPreferences (JSON versionado por chave).
- Operações de adicionar, editar e excluir plantas.
- Metadados de cultivo: ambiente, método, tamanho/tipo de vaso, substratos, foto local e data de cadastro.
- Diagnóstico visual separado de diagnóstico real: a tela informa que IA ainda não está conectada.
- Checklist de observação e captura/seleção de imagem.
- Testes unitários de serialização, persistência, CRUD e widget inicial.
- Workflow de CI para formatação, análise, testes e APK release.

## Limitações conhecidas
- A lista inicial é composta por dados de demonstração. O cadastro novo é salvo localmente no dispositivo.
- SharedPreferences atende ao MVP; antes de grandes volumes, histórico complexo ou sincronização multi-dispositivo, migrar para SQLite/Drift com migrações.
- Foto é armazenada como caminho local; não há backup ou sincronização de arquivo.
- Não existe inferência de IA, identificação de espécie, diagnóstico fitossanitário, previsão de recuperação, sensor ou clima conectado.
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
