import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../plants/data/plant_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});
  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _busy = false;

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
        content: const Text('A restauração substitui as plantas e os relatórios de IA atuais pelos dados do arquivo. Faça uma exportação antes, se quiser guardar o estado atual.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Escolher arquivo')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final selected = picked.files.single;
      final bytes = selected.bytes ?? (selected.path == null ? null : await File(selected.path!).readAsBytes());
      if (bytes == null) throw const FormatException('Não foi possível ler o arquivo selecionado.');
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) throw const FormatException('O arquivo não contém um objeto de backup válido.');
      await ref.read(plantStoreProvider).restoreBackup(Map<String, dynamic>.from(decoded));
      if (mounted) _message('Backup restaurado com sucesso.');
    } catch (error) {
      _message('Falha ao restaurar backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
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
      if (_busy) const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
      const SizedBox(height: 12),
      const Text('A importação substitui os dados locais. As fotografias disponíveis são incorporadas ao JSON e restauradas no armazenamento privado do aparelho. Fotos antigas cujos arquivos já não existam no dispositivo de origem não podem ser recuperadas.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 8),
      const Text('O compartilhamento permite salvar o arquivo no Google Drive manualmente. A sincronização automática com uma conta Google ainda não está habilitada.', style: TextStyle(color: Colors.white70)),
    ]),
  );
}
