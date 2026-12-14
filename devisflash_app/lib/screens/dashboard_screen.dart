import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/quote.dart';
import '../models/quote_summary.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({required this.api, super.key});

  final ApiService api;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashboardData> _dashboard;
  _QuoteFilter _filter = _QuoteFilter.all;
  final Set<int> _downloadingPdfIds = {};

  @override
  void initState() {
    super.initState();
    _dashboard = _loadDashboard();
  }

  Future<_DashboardData> _loadDashboard() async {
    final summary = await widget.api.getSummary();
    final quotes = await widget.api.getQuotes();
    return _DashboardData(summary, quotes);
  }

  Future<void> _refresh() async {
    final dashboard = _loadDashboard();
    setState(() => _dashboard = dashboard);
    await dashboard;
  }

  Future<void> _shareQuote(Quote quote) async {
    final url = widget.api.publicQuoteUrl(quote.publicToken);
    try {
      await Share.share(
        'Bonjour ${quote.clientName}, voici votre devis ${quote.reference} : $url',
        subject: 'Votre devis ${quote.reference}',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Partage impossible : $error')),
      );
    }
  }

  Future<void> _downloadQuotePdf(Quote quote) async {
    setState(() => _downloadingPdfIds.add(quote.id));
    try {
      final bytes = await widget.api.downloadQuotePdf(quote.id);
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: '${quote.reference}.pdf',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF indisponible : $error')),
      );
    } finally {
      if (mounted) setState(() => _downloadingPdfIds.remove(quote.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: FutureBuilder<_DashboardData>(
          future: _dashboard,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _LoadError(
                message: 'Chargement impossible : ${snapshot.error}',
                onRetry: () => setState(() => _dashboard = _loadDashboard()),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!;
            final visibleQuotes = data.quotes
                .where((quote) => _filter.matches(quote.status))
                .take(8)
                .toList();
            return RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _Greeting(date: DateTime.now()),
                        const SizedBox(height: 20),
                        _PendingCard(
                          amount: data.summary.pendingTotal,
                          count: data.summary.pendingCount,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _CompactKpiCard(
                                title: 'Signés',
                                amount: data.summary.signedTotal,
                                count: data.summary.signedCount,
                                color: AppTheme.signed,
                                icon: Icons.draw_outlined,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _CompactKpiCard(
                                title: 'Encaissés',
                                amount: data.summary.paidTotal,
                                count: data.summary.paidCount,
                                color: AppTheme.paid,
                                icon: Icons.account_balance_wallet_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Devis récents',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              '${data.quotes.length}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(width: 4),
                            Text('devis',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _FilterRow(
                          selected: _filter,
                          onSelected: (filter) =>
                              setState(() => _filter = filter),
                        ),
                        const SizedBox(height: 14),
                      ]),
                    ),
                  ),
                  if (data.quotes.isEmpty || visibleQuotes.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        onCreate: () => context.push('/quotes/new'),
                        filtered: data.quotes.isNotEmpty,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      sliver: SliverList.separated(
                        itemCount: visibleQuotes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _QuoteCard(
                          quote: visibleQuotes[index],
                          onShare: () => _shareQuote(visibleQuotes[index]),
                          onPdf: () => _downloadQuotePdf(visibleQuotes[index]),
                          pdfLoading: _downloadingPdfIds
                              .contains(visibleQuotes[index].id),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.push('/quotes/new'),
              icon: const Icon(Icons.add, size: 22),
              label: const Text('Nouveau devis'),
            ),
          ),
        ),
      );
}

enum _QuoteFilter {
  all('Tous'),
  pending('En attente'),
  signed('Signés'),
  paid('Encaissés');

  const _QuoteFilter(this.label);

  final String label;

  bool matches(String status) => switch (this) {
        all => true,
        pending => status == 'Draft' || status == 'Sent',
        signed => status == 'Signed',
        paid => status == 'Paid',
      };
}

class _DashboardData {
  const _DashboardData(this.summary, this.quotes);

  final QuoteSummary summary;
  final List<Quote> quotes;
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('DevisFlash',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  )),
          const SizedBox(height: 8),
          Text('Bonjour', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 3),
          Text(_formatDate(date),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.muted,
                  )),
        ],
      );
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.amount, required this.count});

  final double amount;
  final int count;

  @override
  Widget build(BuildContext context) => Card(
        color: AppTheme.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'EN ATTENTE DE VALIDATION',
                      style: TextStyle(
                        color: Color(0xffCBD5E1),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xff334155),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$count en cours',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                _money(amount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                  fontFeatures: AppTheme.financialFigures,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Montant total des devis à valider',
                style: TextStyle(color: Color(0xffCBD5E1), fontSize: 13),
              ),
            ],
          ),
        ),
      );
}

class _CompactKpiCard extends StatelessWidget {
  const _CompactKpiCard({
    required this.title,
    required this.amount,
    required this.count,
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _money(amount),
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    fontFeatures: AppTheme.financialFigures,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count devis',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.muted),
              ),
            ],
          ),
        ),
      );
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.selected, required this.onSelected});

  final _QuoteFilter selected;
  final ValueChanged<_QuoteFilter> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _QuoteFilter.values
              .map(
                (filter) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label),
                    selected: selected == filter,
                    labelStyle: TextStyle(
                      color: selected == filter ? Colors.white : AppTheme.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => onSelected(filter),
                  ),
                ),
              )
              .toList(),
        ),
      );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({
    required this.quote,
    required this.onShare,
    required this.onPdf,
    required this.pdfLoading,
  });

  final Quote quote;
  final VoidCallback onShare;
  final VoidCallback onPdf;
  final bool pdfLoading;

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
                    Text(
                      quote.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${quote.reference} · ${_formatShortDate(quote.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 9),
                    _StatusBadge(status: quote.status),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _money(quote.totalTTC),
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.financialFigures,
                    ),
                  ),
                  const SizedBox(height: 5),
                  IconButton.filledTonal(
                    tooltip: 'Télécharger ou consulter le PDF',
                    visualDensity: VisualDensity.compact,
                    onPressed: pdfLoading ? null : onPdf,
                    icon: pdfLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    style: IconButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      backgroundColor: const Color(0xffEFF6FF),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Relancer ou partager le devis',
                    visualDensity: VisualDensity.compact,
                    onPressed: onShare,
                    icon: const Icon(Icons.ios_share, size: 18),
                    style: IconButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      backgroundColor: const Color(0xffEFF6FF),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (status) {
      'Sent' => ('En attente', AppTheme.pending, const Color(0xffFEF3C7)),
      'Signed' => ('Signé', AppTheme.signed, const Color(0xffDBEAFE)),
      'Paid' => ('Encaissé', AppTheme.paid, const Color(0xffD1FAE5)),
      'Expired' => ('Expiré', const Color(0xffB91C1C), const Color(0xffFEE2E2)),
      _ => ('Brouillon', AppTheme.muted, const Color(0xffF1F5F9)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate, required this.filtered});

  final VoidCallback onCreate;
  final bool filtered;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: Color(0xffDBEAFE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: AppTheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                filtered
                    ? 'Aucun devis dans ce filtre'
                    : 'Prêt à chiffrer votre premier chantier ?',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                filtered
                    ? 'Choisissez un autre statut pour afficher vos devis.'
                    : 'Créez un devis clair et envoyez-le à votre client en quelques instants.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppTheme.muted),
              ),
              if (!filtered) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add),
                  label: const Text('Créer un devis en 1 min'),
                ),
              ],
            ],
          ),
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 42, color: AppTheme.muted),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
}

String _money(double amount) =>
    '${amount.toStringAsFixed(2).replaceAll('.', ',')} €';

String _formatDate(DateTime date) {
  const weekdays = [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche'
  ];
  const months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];
  return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]} ${date.year}';
}

String _formatShortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
