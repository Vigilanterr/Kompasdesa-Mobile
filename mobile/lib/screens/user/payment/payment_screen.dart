import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';

class PaymentScreen extends StatefulWidget {
  final int orderId;
  final String redirectUrl;
  final String? snapToken;
  final num total;
  final String? orderLabel;

  const PaymentScreen({
    super.key,
    required this.orderId,
    required this.redirectUrl,
    this.snapToken,
    required this.total,
    this.orderLabel,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;
  bool _checking = false;
  String? _statusMessage;
  Color? _statusColor;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
          onWebResourceError: (err) {
            if (err.isForMainFrame == true) {
              setState(() {
                _loading = false;
                _error = err.description;
              });
            }
          },
          onNavigationRequest: (request) {
            final url = request.url;
            if (url.contains('app.kompasdesa.site/payment/finish') ||
                url.contains('transaction_status=')) {
              _checkStatus(fromCallback: true);
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
  }

  Future<void> _checkStatus({bool fromCallback = false}) async {
    if (_checking) return;
    setState(() {
      _checking = true;
      if (!fromCallback) _statusMessage = null;
    });
    try {
      final res = await Api.paymentByOrder(widget.orderId);
      final payment = res['payment'] is Map
          ? Map<String, dynamic>.from(res['payment'])
          : null;
      final status = payment?['status']?.toString();
      final orderStatus = res['order_status']?.toString();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (status == 'paid' ||
          orderStatus == 'confirmed' ||
          orderStatus == 'processing' ||
          orderStatus == 'shipped' ||
          orderStatus == 'completed') {
        setState(() {
          _statusMessage = l10n.payment_success;
          _statusColor = const Color(0xFF1B7F5A);
        });
        if (fromCallback) {
          await Future.delayed(const Duration(milliseconds: 900));
          if (mounted) Navigator.pop(context, 'paid');
        }
      } else if (status == 'pending') {
        setState(() {
          _statusMessage = l10n.payment_pending;
          _statusColor = const Color(0xFF9A6B0B);
        });
      } else if (status == 'expired') {
        setState(() {
          _statusMessage = l10n.payment_expired;
          _statusColor = const Color(0xFFC0392B);
        });
      } else if (status == 'failed') {
        setState(() {
          _statusMessage = l10n.payment_failed;
          _statusColor = const Color(0xFFC0392B);
        });
      } else {
        setState(() {
          _statusMessage = l10n.payment_pending;
          _statusColor = const Color(0xFF9A6B0B);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = pesanError(e);
          _statusColor = const Color(0xFFC0392B);
        });
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(
            context,
            _statusColor == const Color(0xFF1B7F5A) ? 'paid' : null,
          ),
        ),
        title: Text(l10n.payment_title),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/logo_warna.png',
                      height: 28,
                      width: 28,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'KompasDesa',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkGreen,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        l10n.payment_summary,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _infoRow(
                  l10n.payment_orderNumber,
                  widget.orderLabel ?? '#${widget.orderId}',
                ),
                const SizedBox(height: 4),
                _infoRow(l10n.payment_total, rupiah(widget.total), bold: true),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.payment_poweredBy,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: (_statusColor ?? AppTheme.primary).withValues(
                        alpha: 0.08,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _statusColor ?? AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                if (_error != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 42,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.payment_loadError,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _error = null;
                                _loading = true;
                              });
                              _controller.loadRequest(
                                Uri.parse(widget.redirectUrl),
                              );
                            },
                            child: Text(l10n.payment_retry),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  WebViewWidget(controller: _controller),
                if (_loading && _error == null)
                  const ColoredBox(
                    color: Colors.white,
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _checking ? null : () => _checkStatus(),
                  icon: _checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(
                    _checking
                        ? l10n.common_processing
                        : l10n.payment_checkStatus,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool bold = false}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: bold ? AppTheme.primary : AppTheme.textPrimary,
        ),
      ),
    ],
  );
}
