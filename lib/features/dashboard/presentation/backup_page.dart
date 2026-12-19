import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saf/saf.dart';
import 'package:saf_stream/saf_stream.dart';
import '../../plants/data/plant_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});
  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  static const _syncUriKey = 'meu_jardim_ai.backup.sync_document_uri.v1';
  static const _syncNameKey = 'meu_jardim_ai.backup.sync_document_name.v1';
  bool _busy = false;
  String? _syncFileName;

  @override
  void initState() {
    super.initState();
    _loadSyncReference();
  }

  Future<void> _loadSyncReference() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _syncFileName = preferences.getString(_syncNameKey));
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final backup = await ref.read(plantStoreProvider).createBackup();
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/meu-jardim-ai-backup.json');
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(backup), flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'Backup do Meu Jardim AI');
    } catch (error) {
      _message('Não foi possível exportar o backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar backup?'),
        content: const Text('A restauração substitui os dados locais pelos dados do arquivo. Faça uma exportação antes, se quiser guardar o estado atual.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Escolher arquivo')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      final document = await Saf().pickFile(
        mimeTypes: const ['application/json', 'text/json', 'application/octet-stream'],
        persistablePermission: true,
      );
      if (document == null) return;
      final bytes = await Saf().readFileBytes(document.uri);
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) throw const FormatException('O arquivo não contém um objeto de backup válido.');
      await ref.read(plantStoreProvider).restoreBackup(Map<String, dynamic>.from(decoded));
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_syncUriKey, document.uri);
      await preferences.setString(_syncNameKey, document.name);
      if (mounted) {
        setState(() => _syncFileName = document.name);
        _message('Backup restaurado. O arquivo foi vinculado para sincronização de dados.');
      }
    } catch (error) {
      _message('Falha ao restaurar backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncData() async {
    setState(() => _busy = true);
    try {
      final preferences = await SharedPreferences.getInstance();
      final uri = preferences.getString(_syncUriKey);
      if (uri == null || uri.isEmpty) {
        _message('Nenhum arquivo está vinculado. Importe um backup para selecionar o arquivo de sincronização.');
        return;
      }

      // Não removemos a referência quando o provedor falha temporariamente.
      // Tentamos ler o documento vinculado e só alteramos a referência em uma nova importação.
      final remoteBytes = await Saf().readFileBytes(uri);
      final decoded = jsonDecode(utf8.decode(remoteBytes));
      if (decoded is! Map) {
        throw const FormatException('O arquivo vinculado não contém um backup JSON válido.');
      }
      final remoteBackup = Map<String, dynamic>.from(decoded);
      final store = ref.read(plantStoreProvider);
      final direction = await store.mergeBackup(remoteBackup);

      if (direction == 'local') {
        final localData = await store.createDataOnlyBackup();
        final timestamp = DateTime.now();
        localData['exportedAt'] = timestamp.toUtc().toIso8601String();
        final bytes = Uint8List.fromList(
          utf8.encode(const JsonEncoder.withIndent('  ').convert(localData)),
        );
        await SafStream().writeFileUriBytes(uri, bytes);
        await store.markBackupSynchronized(timestamp);
        if (mounted) {
          _message('Merge concluído: os dados mais recentes do aplicativo foram salvos no arquivo "${_syncFileName ?? 'backup.json'}".');
        }
      } else if (direction == 'remote') {
        if (mounted) {
          _message('Merge concluído: o arquivo estava mais atualizado e seus dados foram aplicados ao aplicativo. As fotos locais foram preservadas.');
        }
      } else {
        if (mounted) _message('Os dados do aplicativo e do arquivo já estão sincronizados.');
      }
    } catch (error) {
      _message('Não foi possível sincronizar o arquivo vinculado. A referência foi mantida; verifique o acesso ao documento e tente novamente. Detalhes: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgetSyncReference() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_syncUriKey);
    await preferences.remove(_syncNameKey);
    if (mounted) {
      setState(() => _syncFileName = null);
      _message('Referência de sincronização removida. O arquivo não foi apagado.');
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Backup e restauração')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Card(child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.cloud_sync, size: 34),
          SizedBox(height: 8),
          Text('Seus dados em um arquivo JSON', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text('O backup inclui plantas, fotografias existentes, cronogramas, relatórios e histórico de exclusões em um arquivo portátil. Guarde-o em um local seguro, como Google Drive.'),
        ]),
      )),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _busy ? null : _export, icon: const Icon(Icons.ios_share), label: const Text('Exportar e compartilhar backup')),
      OutlinedButton.icon(onPressed: _busy ? null : _import, icon: const Icon(Icons.restore), label: const Text('Importar / restaurar backup')),
      const SizedBox(height: 8),
      FilledButton.tonalIcon(
        onPressed: _busy ? null : _syncData,
        icon: const Icon(Icons.sync),
        label: const Text('Sincronizar dados'),
      ),
      if (_syncFileName != null) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.link, color: Colors.green),
          title: const Text('Arquivo vinculado'),
          subtitle: Text(_syncFileName!, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: IconButton(
            tooltip: 'Desvincular arquivo',
            onPressed: _busy ? null : _forgetSyncReference,
            icon: const Icon(Icons.link_off),
          ),
        ),
      ] else
        const Text('Importe um arquivo JSON para vinculá-lo à sincronização.', style: TextStyle(color: Colors.white70)),
      if (_busy) const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
      const SizedBox(height: 12),
      const Text('A importação substitui os dados locais. A sincronização compara as datas de alteração local e remota e aplica os dados da versão mais recente. Quando o aplicativo estiver mais atualizado, grava os dados no arquivo vinculado; quando o arquivo estiver mais atualizado, importa os dados para o aplicativo. O acesso ao documento é concedido pelo seletor do Android e pode depender do provedor de armazenamento.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 8),
      const Text('A exportação compartilhada inclui fotografias disponíveis. A sincronização não envia fotografias. A referência ao arquivo permanece salva mesmo quando uma tentativa falha e só muda quando outro arquivo é importado.', style: TextStyle(color: Colors.white70)),
    ]),
  );
}
