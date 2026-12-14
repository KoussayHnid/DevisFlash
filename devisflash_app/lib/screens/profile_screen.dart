import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../services/api_error_message.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    required this.authService,
    super.key,
  });

  final ApiService api;
  final AuthService authService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyName = TextEditingController();
  final _fullName = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _taxId = TextEditingController();
  final _paymentTerms = TextEditingController();
  String _currency = '€';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<String> get _currencies => {'€', 'DT', _currency}.toList();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _companyName.dispose();
    _fullName.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _taxId.dispose();
    _paymentTerms.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.api.getProfile();
      if (!mounted) return;
      _fillForm(profile);
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  void _fillForm(AuthUser profile) {
    _companyName.text = profile.companyName;
    _fullName.text = profile.fullName;
    _address.text = profile.address;
    _phone.text = profile.phone;
    _email.text = profile.email;
    _taxId.text = profile.taxId;
    _paymentTerms.text = profile.paymentTerms;
    _currency = profile.currency;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final profile = await widget.api.updateProfile(
        fullName: _fullName.text.trim(),
        companyName: _companyName.text.trim(),
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        taxId: _taxId.text.trim(),
        currency: _currency,
        paymentTerms: _paymentTerms.text.trim(),
      );
      await widget.authService.updateUser(profile);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coordonnées enregistrées.')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _loading
      ? const Center(child: CircularProgressIndicator())
      : _error != null && _companyName.text.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Chargement impossible : $_error',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  Text(
                    'Coordonnées professionnelles',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ces informations apparaîtront sur vos devis PDF.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _field(
                    _companyName,
                    'Nom de l’entreprise',
                    icon: Icons.storefront_outlined,
                  ),
                  _field(
                    _fullName,
                    'Nom complet',
                    icon: Icons.person_outline,
                  ),
                  _field(
                    _address,
                    'Adresse professionnelle',
                    icon: Icons.location_on_outlined,
                    maxLines: 2,
                  ),
                  _field(
                    _phone,
                    'Téléphone',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  _field(
                    _email,
                    'Adresse e-mail',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => value == null ||
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value.trim())
                        ? 'Saisissez une adresse e-mail valide.'
                        : null,
                  ),
                  _field(
                    _taxId,
                    'Identifiant fiscal (SIRET / matricule fiscal)',
                    icon: Icons.badge_outlined,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: const InputDecoration(
                      labelText: 'Devise',
                      prefixIcon: Icon(Icons.currency_exchange_outlined),
                    ),
                    items: _currencies
                        .map((currency) => DropdownMenuItem(
                              value: currency,
                              child: Text(currency),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _currency = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _paymentTerms,
                    'Conditions de paiement',
                    icon: Icons.receipt_long_outlined,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _saving ? null : _saveProfile,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ],
              ),
            );

  Widget _field(
    TextEditingController controller,
    String label, {
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: TextCapitalization.sentences,
          maxLines: maxLines,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
          ),
          validator: validator ??
              (value) => value == null || value.trim().isEmpty
                  ? 'Champ obligatoire.'
                  : null,
        ),
      );
}
