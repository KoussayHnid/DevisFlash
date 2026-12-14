import 'package:flutter/material.dart';

import '../models/service_item.dart';
import '../services/api_error_message.dart';
import '../services/api_service.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({required this.api, super.key});

  final ApiService api;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  static const _units = {
    'forfait': 'Forfait',
    'heure': 'Heure',
    'm²': 'm²',
    'pièce': 'Pièce',
  };
  static const _vatRates = [0.0, 10.0, 19.0, 20.0];

  final _search = TextEditingController();
  late Future<List<ServiceItem>> _items;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _items = widget.api.getServiceItems();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _items = widget.api.getServiceItems());

  Future<void> _openServiceForm({ServiceItem? item}) async {
    final values = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _ServiceFormSheet(
        item: item,
        units: _units,
        vatRates: _vatRates,
      ),
    );
    if (values == null || !mounted) return;

    try {
      final price = double.parse(values['unitPriceHT']!);
      final vat = double.parse(values['defaultVatRate']!);
      if (item == null) {
        await widget.api.createServiceItem(
          title: values['title']!,
          description: values['description']!,
          unitPriceHT: price,
          defaultVatRate: vat,
          unit: values['unit']!,
        );
      } else {
        await widget.api.updateServiceItem(
          item.id,
          title: values['title']!,
          description: values['description']!,
          unitPriceHT: price,
          defaultVatRate: vat,
          unit: values['unit']!,
        );
      }
      if (mounted) {
        _reload();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(item == null ? 'Service ajouté.' : 'Service modifié.')),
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

  Future<void> _deleteItem(ServiceItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce service ?'),
        content: Text(item.title),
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
      await widget.api.deleteServiceItem(item.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service supprimé.')),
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
                  hintText: 'Rechercher une prestation',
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
              child: FutureBuilder<List<ServiceItem>>(
                future: _items,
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

                  final allItems = snapshot.data!;
                  final items = allItems
                      .where((item) =>
                          item.title.toLowerCase().contains(_query) ||
                          item.description.toLowerCase().contains(_query) ||
                          item.unit.toLowerCase().contains(_query))
                      .toList();
                  if (items.isEmpty) {
                    return _MessageState(
                      message: allItems.isEmpty
                          ? 'Votre catalogue est vide. Ajoutez vos premières prestations.'
                          : 'Aucun service ne correspond à cette recherche.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      final request = widget.api.getServiceItems();
                      setState(() => _items = request);
                      await request;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _ServiceCard(
                          item: item,
                          onEdit: () => _openServiceForm(item: item),
                          onDelete: () => _deleteItem(item),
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
            onPressed: _openServiceForm,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un service'),
          ),
        ),
      );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final ServiceItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title,
                        style: Theme.of(context).textTheme.titleMedium),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(item.description,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '${item.unit} · TVA ${_formatNumber(item.defaultVatRate)} %',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_formatNumber(item.unitPriceHT)} €',
                    style: const TextStyle(
                      color: Color(0xff0F172A),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Text('HT',
                      style: TextStyle(color: Color(0xff64748B), fontSize: 11)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Modifier le service',
                        visualDensity: VisualDensity.compact,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Supprimer le service',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 19),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _ServiceFormSheet extends StatefulWidget {
  const _ServiceFormSheet({
    required this.units,
    required this.vatRates,
    this.item,
  });

  final ServiceItem? item;
  final Map<String, String> units;
  final List<double> vatRates;

  @override
  State<_ServiceFormSheet> createState() => _ServiceFormSheetState();
}

class _ServiceFormSheetState extends State<_ServiceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item?.title ?? '');
  late final _description =
      TextEditingController(text: widget.item?.description ?? '');
  late final _price = TextEditingController(
    text: widget.item?.unitPriceHT.toString() ?? '',
  );
  late String _unit = widget.units.containsKey(widget.item?.unit)
      ? widget.item!.unit
      : 'forfait';
  late double _vatRate = widget.vatRates.contains(widget.item?.defaultVatRate)
      ? widget.item!.defaultVatRate
      : 20;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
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
                    widget.item == null
                        ? 'Ajouter un service'
                        : 'Modifier le service',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                        labelText: 'Titre de la prestation *'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration:
                        const InputDecoration(labelText: 'Prix unitaire HT *'),
                    validator: _priceValidator,
                  ),
                  const SizedBox(height: 16),
                  const Text('Unité',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: widget.units.entries
                        .map(
                          (entry) => ChoiceChip(
                            label: Text(entry.value),
                            selected: _unit == entry.key,
                            onSelected: (_) =>
                                setState(() => _unit = entry.key),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('TVA',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: widget.vatRates
                        .map(
                          (rate) => ChoiceChip(
                            label: Text('${_formatNumber(rate)} %'),
                            selected: _vatRate == rate,
                            onSelected: (_) => setState(() => _vatRate = rate),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        labelText: 'Description (facultatif)'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) return;
                      Navigator.pop(context, {
                        'title': _title.text.trim(),
                        'description': _description.text.trim(),
                        'unitPriceHT': _price.text.trim().replaceAll(',', '.'),
                        'unit': _unit,
                        'defaultVatRate': _vatRate.toString(),
                      });
                    },
                    child: Text(widget.item == null
                        ? 'Enregistrer le service'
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

String? _priceValidator(String? value) {
  final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
  if (parsed == null || !parsed.isFinite || parsed < 0) {
    return 'Saisissez un prix valide.';
  }
  return null;
}

String _formatNumber(double number) => number
    .toStringAsFixed(number.truncateToDouble() == number ? 0 : 2)
    .replaceAll('.', ',');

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
