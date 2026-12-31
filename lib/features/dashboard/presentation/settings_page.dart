import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../features/plants/data/plant_providers.dart';
import '../../../features/reminders/data/care_notification_service.dart';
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
        subtitle: const Text('Alertas locais de cuidados no horário escolhido'),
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
          applicationVersion: '0.8.0+8',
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

class _NotificationSettingsPage extends ConsumerStatefulWidget {
  const _NotificationSettingsPage();

  @override
  ConsumerState<_NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends ConsumerState<_NotificationSettingsPage> {
  bool _careReminders = false;
  bool _overdueReminders = true;
  bool _loading = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final parts = (prefs.getString('meu_jardim_ai.notifications.time') ?? '09:00').split(':');
    final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (!mounted) return;
    setState(() {
      _careReminders = prefs.getBool('meu_jardim_ai.notifications.local_care_enabled.v1') ?? false;
      _overdueReminders = prefs.getBool('meu_jardim_ai.notifications.overdue') ?? true;
      _reminderTime = TimeOfDay(
        hour: hour != null && hour >= 0 && hour <= 23 ? hour : 9,
        minute: minute != null && minute >= 0 && minute <= 59 ? minute : 0,
      );
      _loading = false;
    });
  }

  Future<void> _refreshSchedule() async {
    try {
      await CareNotificationService.instance.synchronize(
        ref.read(plantStoreProvider).plants,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agenda de notificações atualizada.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar as notificações. Verifique as permissões do Android.')),
        );
      }
    }
  }

  Future<void> _setCare(bool value) async {
    if (value) {
      final granted = await CareNotificationService.instance.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permissão de notificações não concedida. Ative-a nas configurações do Android.')),
          );
        }
        return;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('meu_jardim_ai.notifications.local_care_enabled.v1', value);
    if (!mounted) return;
    setState(() => _careReminders = value);
    await _refreshSchedule();
  }

  Future<void> _setOverdue(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('meu_jardim_ai.notifications.overdue', value);
    if (!mounted) return;
    setState(() => _overdueReminders = value);
    await _refreshSchedule();
  }

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(context: context, initialTime: _reminderTime);
    if (selected == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'meu_jardim_ai.notifications.time',
      '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}',
    );
    setState(() => _reminderTime = selected);
    await _refreshSchedule();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notificações')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
      SwitchListTile(
        title: const Text('Notificações de cuidados'),
        subtitle: const Text('Agenda alertas locais para rega, poda, adubação e outros cuidados.'),
        value: _careReminders,
        onChanged: _setCare,
      ),
      SwitchListTile(
        title: const Text('Avisar sobre cuidados atrasados'),
        subtitle: const Text('Quando abrir o aplicativo, agenda um aviso para cuidados já vencidos.'),
        value: _overdueReminders,
        onChanged: _careReminders ? _setOverdue : null,
      ),
      ListTile(
        leading: const Icon(Icons.schedule),
        title: const Text('Horário dos lembretes'),
        subtitle: Text('Todos os dias às ${_reminderTime.format(context)} (horário local do aparelho)'),
        trailing: const Icon(Icons.chevron_right),
        enabled: _careReminders,
        onTap: _careReminders ? _chooseTime : null,
      ),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Os avisos são agendados localmente neste aparelho, sem depender de internet. O Android pode entregar notificações inexatas com alguns minutos de diferença para economizar bateria. Se o sistema negar a permissão, habilite notificações para Meu Jardim AI nas configurações do aparelho.',
          style: TextStyle(color: Colors.white70),
        ),
      ),
    ]),
  );
}
