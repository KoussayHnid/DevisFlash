import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../models/client.dart';
import '../models/quote.dart';
import '../models/service_item.dart';
import '../services/api_service.dart';

class CreateQuoteScreen extends StatefulWidget {
  const CreateQuoteScreen({
    required this.api,
    this.initialClientId,
    super.key,
  });

  final ApiService api;
  final int? initialClientId;

  @override
  State<CreateQuoteScreen> createState() => _CreateQuoteScreenState();
}

class _CreateQuoteScreenState extends State<CreateQuoteScreen> {
  List<Client> _clients = [];
  List<ServiceItem> _catalog = [];
  final Map<int, _SelectedLine> _lines = {};
  int? _clientId;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    try {
      final clients = await widget.api.getClients();
      final catalog = await widget.api.getServiceItems();
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _catalog = catalog;
        _clientId = clients.any((client) => client.id == widget.initialClientId)
            ? widget.initialClientId
            : (clients.isEmpty ? null : clients.first.id);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  void _addItem(ServiceItem item) {
    setState(() {
      final current = _lines[item.id];
      if (current == null) {
        _lines[item.id] = _SelectedLine(item: item);
      } else {
        current.quantity += 1;
      }
    });
  }

  double get _totalTtc => _lines.values.fold<double>(0.0, (total, line) {
        final lineHt = line.quantity * line.item.unitPriceHT;
        final lineVat = lineHt * line.item.defaultVatRate / 100;
        return total +
            (lineHt * 100).round() / 100 +
            (lineVat * 100).round() / 100;
      });

  Future<void> _saveAndShare() async {
    if (_clientId == null || _lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Choisissez un client et au moins une prestation.')),
      );
      return;
    }
    setState(() => _saving = true);
    late final Quote quote;
    try {
      quote = await widget.api.createQuote(
        clientId: _clientId!,
        lines: _lines.values
            .map((line) => {
                  'description': line.item.title,
                  'unit': line.item.unit,
                  'quantity': line.quantity,
                  'unitPriceHT': line.item.unitPriceHT,
                  'vatRate': line.item.defaultVatRate,
                })
            .toList(),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enregistrement impossible : $error')),
      );
      setState(() => _saving = false);
      return;
    }

    try {
      final pdfBytes = await widget.api.downloadQuotePdf(quote.id);
      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: '${quote.reference}.pdf',
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Devis enregistré, mais PDF indisponible : $error'),
          ),
        );
      }
    }
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Chargement impossible : $_loadError',
                          textAlign: TextAlign.center),
                    ),
                  )
                : _buildForm(context),
        bottomNavigationBar: _loading || _loadError != null
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total TTC',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        Text(_money(_totalTtc),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Theme.of(context).colorScheme.primary,
                                )),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveAndShare,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send_outlined),
                        label: Text(_saving
                            ? 'Enregistrement...'
                            : 'Enregistrer & PDF'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      );

  Widget _buildForm(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text('Client', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _clientId,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
            hint: const Text('Sélectionner un client'),
            items: _clients
                .map((client) => DropdownMenuItem(
                      value: client.id,
                      child: Text(client.fullName,
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _clientId = value),
          ),
          const SizedBox(height: 24),
          Text('Ajouter une prestation',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (_catalog.isEmpty)
            const Text(
                'Votre catalogue est vide. Ajoutez une prestation depuis Catalogue.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _catalog
                  .map((item) => ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label:
                            Text('${item.title} · ${_money(item.unitPriceHT)}'),
                        onPressed: () => _addItem(item),
                      ))
                  .toList(),
            ),
          const SizedBox(height: 24),
          Text('Lignes du devis',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_lines.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Touchez une prestation pour l’ajouter au devis.'),
              ),
            )
          else
            ..._lines.entries.map((entry) {
              final line = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(line.item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                '${_money(line.item.unitPriceHT)} / ${line.item.unit} HT',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Diminuer',
                        onPressed: () => setState(() {
                          if (line.quantity <= 1) {
                            _lines.remove(entry.key);
                          } else {
                            line.quantity -= 1;
                          }
                        }),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(line.quantity.toStringAsFixed(
                          line.quantity.truncateToDouble() == line.quantity
                              ? 0
                              : 1)),
                      IconButton(
                        tooltip: 'Ajouter une unité',
                        onPressed: () => setState(() => line.quantity += 1),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      );
}

class _SelectedLine {
  _SelectedLine({required this.item});

  final ServiceItem item;
  double quantity = 1;
}

String _money(double amount) =>
    '${amount.toStringAsFixed(2).replaceAll('.', ',')} €';
