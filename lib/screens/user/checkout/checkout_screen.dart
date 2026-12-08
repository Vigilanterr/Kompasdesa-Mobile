import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../shared/orders/order_detail_screen.dart';

/// Halaman checkout terpisah. Hanya item terpilih dari keranjang yang diproses.
class CheckoutScreen extends StatefulWidget {
  final List<dynamic> selectedItems;

  const CheckoutScreen({super.key, required this.selectedItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressController = TextEditingController();
  final _cityQuery = TextEditingController();
  bool _saving = false;
  bool _expeditionAvailable = false;
  bool _pickup = true;
  bool _loadingCities = false;
  bool _loadingQuote = false;
  List<dynamic> _cities = [];
  Map<String, dynamic>? _city;
  List<dynamic> _quoteGroups = [];
  final Map<int, Map<String, dynamic>> _chosen = {}; // farmer_id -> service option

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _cityQuery.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _items => widget.selectedItems
      .map((raw) => Map<String, dynamic>.from(raw as Map))
      .toList();

  List<int> get _itemIds => _items
      .map((item) => int.tryParse('${item['id']}') ?? 0)
      .where((id) => id > 0)
      .toList();

  Set<int> get _farmerIds => _items
      .map((item) => int.tryParse('${item['farmer_id']}') ?? 0)
      .where((id) => id > 0)
      .toSet();

  num get _subtotal => _items.fold<num>(0, (sum, item) =>
      sum +
      (num.tryParse('${item['harga_efektif'] ?? item['harga'] ?? 0}') ?? 0) *
          (num.tryParse('${item['jumlah']}') ?? 0));

  // Client-side display only; backend computes the authoritative fee and cost.
  // Fee layanan KompasDesa: 1% dibayar oleh pembeli.
  num get _serviceFee => (_subtotal * 0.01).round();
  num get _shippingCost => _pickup
      ? 0
      : _chosen.values.fold<num>(
          0,
          (sum, option) => sum + (num.tryParse('${option['cost']}') ?? 0),
        );
  num get _total => _subtotal + _serviceFee + _shippingCost;

  Future<void> _loadStatus() async {
    try {
      final status = await Api.shippingStatus();
      if (!mounted) return;
      setState(() {
        _expeditionAvailable = status['available'] == true;
        if (!_expeditionAvailable) _pickup = true;
      });
    } catch (_) {
      // Supplier not configured/reachable: pickup remains the only honest option.
    }
  }

  Future<void> _searchCities(String query) async {
    if (query.trim().length < 2) return;
    setState(() => _loadingCities = true);
    try {
      final cities = await Api.shippingCities(query.trim());
      if (!mounted) return;
      setState(() => _cities = cities);
    } catch (_) {
      if (mounted) setState(() => _cities = []);
    } finally {
      if (mounted) setState(() => _loadingCities = false);
    }
  }

  Future<void> _loadQuote() async {
    final city = _city;
    if (city == null) return;
    setState(() => _loadingQuote = true);
    try {
      final destinationId = int.tryParse('${city['id']}') ?? 0;
      final result = await Api.shippingQuote(
        itemIds: _itemIds,
        destinationCityId: destinationId,
      );
      if (!mounted) return;
      final groups = _list(result['groups']);
      final chosen = <int, Map<String, dynamic>>{};
      for (final raw in groups) {
        final group = Map<String, dynamic>.from(raw as Map);
        final options = _list(group['options']);
        if (options.isEmpty) continue;
        final farmerId = int.tryParse('${group['farmer_id']}') ?? 0;
        chosen[farmerId] = Map<String, dynamic>.from(options.first as Map);
      }
      setState(() {
        _quoteGroups = groups;
        _chosen
          ..clear()
          ..addAll(chosen);
      });
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _loadingQuote = false);
    }
  }

  List<dynamic> _list(dynamic value) =>
      value is List ? value : const <dynamic>[];

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final address = _addressController.text.trim();
    if (_items.isEmpty || _itemIds.length != _items.length) {
      showMessage(context, l10n.checkout_selectService, error: true);
      return;
    }
    if (address.length < 5) {
      showMessage(context, l10n.checkout_addressMin, error: true);
      return;
    }
    if (!_pickup && _chosen.length < _farmerIds.length) {
      showMessage(context, l10n.checkout_selectService, error: true);
      return;
    }
    final confirmed = await confirm(
      context,
      title: l10n.checkout_confirmOrder,
      message: l10n.checkout_confirmTotal(rupiah(_total)),
      confirmLabel: l10n.checkout_continuePay,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      final shipping = <Map<String, dynamic>>[];
      if (_pickup) {
        for (final farmerId in _farmerIds) {
          shipping.add({'farmer_id': farmerId, 'method': 'pickup'});
        }
      } else {
        for (final entry in _chosen.entries) {
          final option = entry.value;
          shipping.add({
            'farmer_id': entry.key,
            'method': 'expedition',
            'destination_city_id': int.tryParse('${_city?['id']}') ?? 0,
            'courier': '${option['courier']}',
            'service': '${option['service']}',
          });
        }
      }
      final orders = await Api.checkout(
        address,
        selectedCartItems: _itemIds,
        shipping: shipping.isEmpty ? null : shipping,
      );
      if (!mounted) return;
      showMessage(context, l10n.checkout_orderCreated);
      final firstId = orders.isEmpty
          ? null
          : int.tryParse('${orders.first['id']}');
      if (firstId != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(id: firstId)),
        );
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkout_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Alamat pengiriman sebagai bagian paling atas
          SectionHeader(title: l10n.checkout_shippingAddress),
          const SizedBox(height: 6),
          _addressField(l10n),
          const SizedBox(height: 18),

          // Opsi fulfillment: Pengiriman vs Ambil Sendiri
          SectionHeader(title: l10n.shipping_title),
          const SizedBox(height: 6),
          _methodTile(
            selected: _pickup,
            icon: Icons.storefront_outlined,
            title: l10n.shipping_selfPickup,
            subtitle: l10n.shipping_selfPickupDesc,
            trailing: l10n.shipping_free,
            onChanged: () => setState(() => _pickup = true),
          ),
          const SizedBox(height: 6),
          _methodTile(
            selected: !_pickup,
            icon: Icons.local_shipping_outlined,
            title: l10n.shipping_expedition,
            subtitle: _expeditionAvailable
                ? l10n.shipping_expeditionDesc
                : l10n.checkout_shippingUnavailable,
            trailing: null,
            enabled: _expeditionAvailable,
            onChanged: () => setState(() => _pickup = false),
          ),
          if (!_pickup && _expeditionAvailable) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _cityQuery,
              decoration: InputDecoration(
                labelText: l10n.checkout_selectService,
                hintText: l10n.checkout_cityHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _loadingCities
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () => _searchCities(_cityQuery.text),
                      ),
              ),
              onSubmitted: _searchCities,
            ),
            const SizedBox(height: 8),
            if (_city != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_city_outlined),
                title: Text('${_city?['name']}'),
                subtitle: Text('${_city?['province']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _city = null;
                    _cities = [];
                    _quoteGroups = [];
                    _chosen.clear();
                  }),
                ),
              ),
              ..._cities
                  .take(5)
                  .map(
                    (raw) => ListTile(
                      dense: true,
                      title: Text('${raw['name']}, ${raw['province']}'),
                      onTap: () async {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          _city = Map<String, dynamic>.from(raw as Map);
                          _cities = [];
                        });
                        await _loadQuote();
                      },
                    ),
                  ),
              if (_city != null && _loadingQuote)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              if (_city != null && !_loadingQuote && _quoteGroups.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    l10n.checkout_serviceUnavailable,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              ..._quoteGroups.map(_buildServiceGroup),
            ],
            const SizedBox(height: 16),

            // Produk yang dipilih
            SectionHeader(title: l10n.checkout_selectedProducts(_items.length)),
            const SizedBox(height: 6),
            ..._items.map(
              (item) => Card(
                child: ListTile(
                  title: Text(
                    '${item['nama_produk'] ?? l10n.checkout_productFallback}',
                  ),
                  subtitle: Text(
                    '${rupiah(item['harga_efektif'])} × ${item['jumlah']} ${item['satuan'] ?? ''}',
                  ),
                  trailing: Text(
                    rupiah(
                      (num.tryParse('${item['harga_efektif']}') ?? 0) *
                          (num.tryParse('${item['jumlah']}') ?? 0),
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Ringkasan pembayaran
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _row(l10n.checkout_subtotal, rupiah(_subtotal)),
                    const SizedBox(height: 6),
                    _row(l10n.checkout_serviceFee, rupiah(_serviceFee)),
                    const SizedBox(height: 6),
                    _row(
                      l10n.checkout_shippingCost,
                      _pickup ? l10n.shipping_free : rupiah(_shippingCost),
                    ),
                    const Divider(height: 20),
                    _row(l10n.checkout_totalPayment, rupiah(_total), bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.checkout_feeNote,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),

            // Tombol bayar
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.payment_outlined),
              label: Text(
                _saving ? l10n.common_processing : l10n.checkout_createAndPay,
              ),
            ),
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _addressField(AppLocalizations l10n) {
    return TextField(
      controller: _addressController,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: l10n.checkout_addressHint,
        prefixIcon: const Icon(Icons.location_on_outlined),
      ),
    );
  }

  Widget _methodTile({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required String? trailing,
    required VoidCallback onChanged,
    bool enabled = true,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: selected ? AppTheme.primary : null),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailing != null) ...[
              Text(trailing, style: TextStyle(color: AppTheme.primary)),
              const SizedBox(width: 8),
            ],
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppTheme.primary : AppTheme.textSecondary,
            ),
          ],
        ),
        enabled: enabled,
        onTap: enabled ? onChanged : null,
      ),
    );
  }

  Widget _buildServiceGroup(dynamic raw) {
    final l10n = AppLocalizations.of(context);
    final group = Map<String, dynamic>.from(raw as Map);
    final farmerId = int.tryParse('${group['farmer_id']}') ?? 0;
    final options = _list(group['options']);
    if (options.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          l10n.checkout_weightUnknown,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      );
    }
    var initialIndex = 0;
    final selectedOption = _chosen[farmerId];
    if (selectedOption != null) {
      final foundIndex = options.indexWhere((rawOption) {
        final option = Map<String, dynamic>.from(rawOption as Map);
        return option['courier']?.toString() ==
                selectedOption['courier']?.toString() &&
            option['service']?.toString() ==
                selectedOption['service']?.toString() &&
            option['cost']?.toString() == selectedOption['cost']?.toString();
      });
      if (foundIndex >= 0) initialIndex = foundIndex;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DropdownButtonFormField<int>(
        key: ValueKey(farmerId),
        initialValue: initialIndex >= 0 ? initialIndex : 0,
        decoration: InputDecoration(
          labelText: l10n.checkout_selectService,
          prefixIcon: const Icon(Icons.local_shipping_outlined),
        ),
        items: [
          for (var i = 0; i < options.length; i++)
            DropdownMenuItem<int>(
              value: i,
              child: Text(_optionLabel(options[i])),
            ),
        ],
        onChanged: (index) {
          if (index == null) return;
          setState(() {
            _chosen[farmerId] = Map<String, dynamic>.from(
              options[index] as Map,
            );
          });
        },
      ),
    );
  }

  String _optionLabel(dynamic raw) {
    final option = Map<String, dynamic>.from(raw as Map);
    final etd = '${option['etd'] ?? ''}'.trim();
    return '${option['courier']} ${option['service']} · ${rupiah(option['cost'])}'
        '${etd.isEmpty ? '' : ' · $etd'}';
  }

  Widget _row(String label, String value, {bool bold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(
        value,
        style: TextStyle(
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: bold ? AppTheme.primary : null,
        ),
      ),
    ],
  );
}