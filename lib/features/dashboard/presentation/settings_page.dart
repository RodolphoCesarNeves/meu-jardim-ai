import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backup_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configurações')),
    body: ListView(children: [
      ListTile(
        leading: const Icon(Icons.person_outline),
        title: const Text('Perfil'),
        subtitle: const Text('Nome e informações do responsável pelo jardim'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _ProfilePage())),
      ),
      ListTile(
        leading: const Icon(Icons.notifications_outlined),
        title: const Text('Notificações'),
        subtitle: const Text('Preferências dos lembretes de cuidados'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _NotificationSettingsPage())),
      ),
      ListTile(
        leading: const Icon(Icons.backup_outlined),
        title: const Text('Backup e restauração'),
        subtitle: const Text('Exportar ou importar seus dados em JSON'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupPage())),
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('Sobre'),
        subtitle: const Text('Versão, recursos e informações do aplicativo'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showAboutDialog(
          context: context,
          applicationName: 'Meu Jardim AI',
          applicationVersion: '0.4.0+4',
          applicationLegalese: 'Organização e acompanhamento do cuidado com plantas. Os diagnósticos por IA são orientativos e não substituem a avaliação de um profissional especializado.',
        ),
      ),
    ]),
  );
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage();
  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _name.text = prefs.getString('meu_jardim_ai.profile.name') ?? '';
    _email.text = prefs.getString('meu_jardim_ai.profile.email') ?? '';
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('meu_jardim_ai.profile.name', _name.text.trim());
    await prefs.setString('meu_jardim_ai.profile.email', _email.text.trim());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil salvo neste dispositivo.')));
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Perfil')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(18), children: [
      TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nome')),
      TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-mail (opcional)')),
      const SizedBox(height: 18),
      FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Salvar perfil')),
    ]),
  );
}

class _NotificationSettingsPage extends StatefulWidget {
  const _NotificationSettingsPage();
  @override
  State<_NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<_NotificationSettingsPage> {
  bool _careReminders = true;
  bool _overdueReminders = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _careReminders = prefs.getBool('meu_jardim_ai.notifications.care') ?? true;
      _overdueReminders = prefs.getBool('meu_jardim_ai.notifications.overdue') ?? true;
      _loading = false;
    });
  }

  Future<void> _set(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notificações')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
      SwitchListTile(
        title: const Text('Lembretes de cuidados'),
        subtitle: const Text('Exibe os cuidados programados na tela de lembretes.'),
        value: _careReminders,
        onChanged: (value) {
          setState(() => _careReminders = value);
          _set('meu_jardim_ai.notifications.care', value);
        },
      ),
      SwitchListTile(
        title: const Text('Destacar cuidados atrasados'),
        subtitle: const Text('Destaca tarefas que passaram da data prevista.'),
        value: _overdueReminders,
        onChanged: (value) {
          setState(() => _overdueReminders = value);
          _set('meu_jardim_ai.notifications.overdue', value);
        },
      ),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Estas preferências controlam a apresentação dentro do aplicativo. Notificações push do Android ainda não estão implementadas.', style: TextStyle(color: Colors.white70)),
      ),
    ]),
  );
}
