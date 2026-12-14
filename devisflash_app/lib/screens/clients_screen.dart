import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/client.dart';
import '../services/api_error_message.dart';
import '../services/api_service.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({required this.api, super.key});

  final ApiService api;

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _search = TextEditingController();
  late Future<List<Client>> _clients;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _clients = widget.api.getClients();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _clients = widget.api.getClients());

  Future<void> _openClientForm({Client? client}) async {
    final values = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _ClientFormSheet(client: client),
    );
    if (values == null || !mounted) return;

    try {
      if (client == null) {
        await widget.api.createClient(
          fullName: values['fullName']!,
          phone: values['phone']!,
          email: values['email']!,
          address: values['address']!,
        );
      } else {
        await widget.api.updateClient(
          client.id,
          fullName: values['fullName']!,
          phone: values['phone']!,
          email: values['email']!,
          address: values['address']!,
        );
      }
      if (mounted) {
        _reload();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(client == null ? 'Client ajouté.' : 'Client modifié.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Enregistrement impossible : ${apiErrorMessage(error)}')),
      );
    }
  }

  Future<void> _deleteClient(Client client) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce client ?'),
        content: Text(client.fullName),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteClient(client.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client supprimé.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Suppression impossible : ${apiErrorMessage(error)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou téléphone',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer la recherche',
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Client>>(
                future: _clients,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _MessageState(
                      message:
                          'Chargement impossible : ${apiErrorMessage(snapshot.error!)}',
                      action: FilledButton(
                        onPressed: _reload,
                        child: const Text('Réessayer'),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allClients = snapshot.data!;
                  final clients = allClients
                      .where((client) =>
                          client.fullName.toLowerCase().contains(_query) ||
                          client.phone.toLowerCase().contains(_query))
                      .toList();
                  if (clients.isEmpty) {
                    return _MessageState(
                      message: allClients.isEmpty
                          ? 'Aucun client enregistré. Ajoutez vos premiers contacts.'
                          : 'Aucun client ne correspond à cette recherche.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      final request = widget.api.getClients();
                      setState(() => _clients = request);
                      await request;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: clients.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final client = clients[index];
                        return _ClientCard(
                          client: client,
                          onCreateQuote: () =>
                              context.push('/quotes/new', extra: client.id),
                          onEdit: () => _openClientForm(client: client),
                          onDelete: () => _deleteClient(client),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: FilledButton.icon(
            onPressed: _openClientForm,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Ajouter un client'),
          ),
        ),
      );
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({
    required this.client,
    required this.onCreateQuote,
    required this.onEdit,
    required this.onDelete,
  });

  final Client client;
  final VoidCallback onCreateQuote;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final initials = client.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xffDBEAFE),
              foregroundColor: const Color(0xff1D4ED8),
              child: Text(
                initials.isEmpty ? '?' : initials,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(client.fullName,
                      style: Theme.of(context).textTheme.titleMedium),
                  if (client.phone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(client.phone,
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                  if (client.address.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(client.address,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 2,
                    children: [
                      TextButton.icon(
                        onPressed: onCreateQuote,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Devis'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xff2563EB),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Modifier le client',
                        visualDensity: VisualDensity.compact,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Supprimer le client',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 19),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClientFormSheet extends StatefulWidget {
  const _ClientFormSheet({this.client});

  final Client? client;

  @override
  State<_ClientFormSheet> createState() => _ClientFormSheetState();
}

class _ClientFormSheetState extends State<_ClientFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _fullName =
      TextEditingController(text: widget.client?.fullName ?? '');
  late final _phone = TextEditingController(text: widget.client?.phone ?? '');
  late final _email = TextEditingController(text: widget.client?.email ?? '');
  late final _address =
      TextEditingController(text: widget.client?.address ?? '');

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.client == null
                        ? 'Ajouter un client'
                        : 'Modifier le client',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _fullName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration:
                        const InputDecoration(labelText: 'Nom complet *'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Téléphone *'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(labelText: 'Adresse'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) return;
                      Navigator.pop(context, {
                        'fullName': _fullName.text.trim(),
                        'phone': _phone.text.trim(),
                        'email': _email.text.trim(),
                        'address': _address.text.trim(),
                      });
                    },
                    child: Text(widget.client == null
                        ? 'Enregistrer le client'
                        : 'Enregistrer les modifications'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Champ obligatoire.' : null;

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 16),
                action!,
              ],
            ],
          ),
        ),
      );
}
