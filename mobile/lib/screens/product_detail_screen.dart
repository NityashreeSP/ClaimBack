import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'add_product_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  bool _loading = true;
  Map<String, dynamic>? _returnData;
  Map<String, dynamic>? _warrantyData;
  Map<String, dynamic>? _paymentData;
  Map<String, dynamic>? _paymentSummary;

  String get _productId => (widget.product['_id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _loading = true);
    await Future.wait([
      _fetchReturnPolicy(),
      _fetchWarranty(),
      _fetchPayment(),
    ]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _fetchReturnPolicy() async {
    try {
      final res = await ApiService.get('/return-policies/$_productId');
      if (mounted) setState(() => _returnData = res);
    } catch (_) {
      if (mounted) setState(() => _returnData = null);
    }
  }

  Future<void> _fetchWarranty() async {
    try {
      final res = await ApiService.get('/warranties/$_productId');
      if (mounted) setState(() => _warrantyData = res);
    } catch (_) {
      if (mounted) setState(() => _warrantyData = null);
    }
  }

  Future<void> _fetchPayment() async {
    try {
      final res = await ApiService.get('/payments/$_productId');
      if (mounted) {
        setState(() {
          _paymentData = res['payment'] as Map<String, dynamic>?;
          _paymentSummary = res['summary'] as Map<String, dynamic>?;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _paymentData = null;
          _paymentSummary = null;
        });
      }
    }
  }

  Future<void> _markInstallmentPaid(int number) async {
    try {
      await ApiService.put('/payments/$_productId/installments/$number', {});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Instalment #$number marked as paid!'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
      await _fetchPayment();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    }
  }

  Future<void> _openEditProduct() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddProductScreen(product: widget.product),
      ),
    );
    if (updated == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _openReturnPolicyDialog() async {
    String returnAvailable = 'yes';
    final daysCtrl = TextEditingController(text: '7');
    final condCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppTheme.cardSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Return Policy',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: returnAvailable,
                decoration: const InputDecoration(
                  labelText: 'Return Available',
                ),
                items: const [
                  DropdownMenuItem(value: 'yes', child: Text('Yes')),
                  DropdownMenuItem(value: 'no', child: Text('No')),
                ],
                onChanged: (v) => setS(() => returnAvailable = v ?? 'yes'),
              ),
              if (returnAvailable == 'yes') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Return Period (days)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: condCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Conditions',
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await ApiService.post('/return-policies/$_productId', {
                  'returnAvailable': returnAvailable,
                  if (returnAvailable == 'yes')
                    'returnPeriodDays': int.tryParse(daysCtrl.text.trim()) ?? 7,
                  if (returnAvailable == 'yes') 'startsFrom': 'deliveryDate',
                  if (returnAvailable == 'yes') 'returnType': 'replacement',
                  if (condCtrl.text.trim().isNotEmpty) 'conditions': condCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    daysCtrl.dispose();
    condCtrl.dispose();
    if (saved == true) _fetchReturnPolicy();
  }

  Future<void> _openWarrantyDialog() async {
    final providerCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final monthsCtrl = TextEditingController(text: '12');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add / Update Warranty',
          style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: providerCtrl,
              decoration: const InputDecoration(labelText: 'Provider Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: contactCtrl,
              decoration: const InputDecoration(labelText: 'Provider Contact'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: monthsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Duration (months)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiService.post('/warranties/$_productId', {
                'hasWarranty': true,
                'warrantyType': 'manufacturer',
                'providerName': providerCtrl.text.trim(),
                'providerContact': contactCtrl.text.trim(),
                'durationMonths': int.tryParse(monthsCtrl.text.trim()) ?? 12,
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    providerCtrl.dispose();
    contactCtrl.dispose();
    monthsCtrl.dispose();
    if (saved == true) _fetchWarranty();
  }

  Future<void> _openEmiDialog() async {
    final totalCtrl = TextEditingController(text: (widget.product['price'] ?? 0).toString());
    final downCtrl = TextEditingController(text: '0');
    final emiCtrl = TextEditingController();
    final tenureCtrl = TextEditingController(text: '6');
    final providerCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add EMI Plan',
          style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: totalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total Price (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: downCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Down Payment (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emiCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'EMI Amount (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tenureCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tenure (months)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: providerCtrl,
                decoration: const InputDecoration(labelText: 'Bank / Provider'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiService.post('/payments/$_productId', {
                'paymentMethod': 'credit_card_emi',
                'totalPrice': double.tryParse(totalCtrl.text.trim()) ?? 0,
                'downPayment': double.tryParse(downCtrl.text.trim()) ?? 0,
                'emiAmount': double.tryParse(emiCtrl.text.trim()) ?? 0,
                'tenureMonths': int.tryParse(tenureCtrl.text.trim()) ?? 6,
                'providerName': providerCtrl.text.trim(),
                'emiStartDate': DateTime.now().toIso8601String().substring(0, 10),
                'dueDayOfMonth': 5,
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    totalCtrl.dispose();
    downCtrl.dispose();
    emiCtrl.dispose();
    tenureCtrl.dispose();
    providerCtrl.dispose();
    if (saved == true) _fetchPayment();
  }

  Future<void> _openCreateClaimDialog() async {
    String claimType = 'warranty';
    final reasonCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Raise a Claim',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: claimType,
                decoration: const InputDecoration(labelText: 'Claim Type'),
                items: const [
                  DropdownMenuItem(value: 'warranty', child: Text('Warranty')),
                  DropdownMenuItem(value: 'return', child: Text('Return')),
                  DropdownMenuItem(value: 'replacement', child: Text('Replacement')),
                  DropdownMenuItem(value: 'repair', child: Text('Repair')),
                ],
                onChanged: (v) => setDialogState(() => claimType = v ?? 'warranty'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Reason / Issue'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.post('/claims/$_productId', {
                    'claimType': claimType,
                    'issueDescription': reasonCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceFirst('Exception: ', '')),
                        backgroundColor: AppTheme.apricotAccent,
                      ),
                    );
                  }
                }
              },
              child: const Text('Submit Claim'),
            ),
          ],
        ),
      ),
    );
    reasonCtrl.dispose();
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Claim submitted successfully!'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
    }
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
    VoidCallback? onAction,
    String actionLabel = 'Add / Edit',
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE6E2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.forestDark.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (onAction != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.forestSpruce,
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  child: Text(actionLabel),
                ),
            ],
          ),
          const Divider(height: 22, color: Color(0xFFE2EBE8)),
          child,
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              k,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final name = (p['productName'] ?? 'Product').toString();
    final brand = (p['brand'] ?? '').toString();
    final seller = (p['sellerName'] ?? '').toString();
    final orderId = (p['orderId'] ?? '—').toString();
    final type = (p['purchaseType'] ?? 'online').toString().toUpperCase();
    final price = (p['price'] ?? 0).toString();
    final pDate = (p['purchaseDate'] ?? '').toString();
    final dDate = (p['deliveryDate'] ?? '').toString();
    final notes = (p['notes'] ?? '').toString();

    final eligibility = _returnData?['eligibility'] as Map<String, dynamic>?;
    final policy = _returnData?['policy'] as Map<String, dynamic>?;
    final warranty = _warrantyData?['warranty'] as Map<String, dynamic>?;
    final statusInfo = _warrantyData?['statusInfo'] as Map<String, dynamic>?;
    final installments = (_paymentSummary?['schedule'] as List<dynamic>?) ??
        (_paymentData?['schedule'] as List<dynamic>?) ??
        [];

    return Scaffold(
      backgroundColor: AppTheme.sageBackground,
      appBar: AppBar(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.forestDark, AppTheme.forestSpruce],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Product',
            onPressed: _openEditProduct,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDetails,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.forestSpruce))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _sectionCard(
                      title: 'Product Details',
                      icon: Icons.shopping_bag_outlined,
                      color: AppTheme.forestSpruce,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _kv('Brand', brand),
                          _kv('Seller', '$seller ($type)'),
                          _kv('Price', '₹$price'),
                          _kv('Order ID', orderId),
                          _kv('Purchase Date', pDate.length >= 10 ? pDate.substring(0, 10) : pDate),
                          if (dDate.isNotEmpty)
                            _kv('Delivery Date', dDate.length >= 10 ? dDate.substring(0, 10) : dDate),
                          if (notes.isNotEmpty) _kv('Notes', notes),
                        ],
                      ),
                    ),
                    _sectionCard(
                      title: 'Return Policy',
                      icon: Icons.keyboard_return,
                      color: const Color(0xFF3E7C74),
                      onAction: _openReturnPolicyDialog,
                      actionLabel: policy == null ? 'Add' : 'Edit',
                      child: policy == null
                          ? const Text(
                              'No return policy recorded for this product.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _kv('Status', (eligibility?['status'] ?? 'unknown').toString().toUpperCase()),
                                if (eligibility?['daysRemaining'] != null)
                                  _kv('Days Remaining', '${eligibility!['daysRemaining']}'),
                                if (policy['returnDeadline'] != null)
                                  _kv('Deadline', policy['returnDeadline'].toString().substring(0, 10)),
                                if (eligibility?['suggestion'] != null)
                                  _kv('Suggestion', eligibility!['suggestion'].toString()),
                              ],
                            ),
                    ),
                    _sectionCard(
                      title: 'Warranty',
                      icon: Icons.verified_user_outlined,
                      color: AppTheme.emeraldActive,
                      onAction: _openWarrantyDialog,
                      actionLabel: warranty == null ? 'Add' : 'Edit',
                      child: warranty == null
                          ? const Text(
                              'No warranty recorded for this product.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _kv('Status', (statusInfo?['status'] ?? 'unknown').toString().toUpperCase()),
                                if (warranty['providerName'] != null)
                                  _kv('Provider', warranty['providerName'].toString()),
                                if (warranty['providerContact'] != null)
                                  _kv('Contact', warranty['providerContact'].toString()),
                                if (warranty['durationMonths'] != null)
                                  _kv('Duration', '${warranty['durationMonths']} months'),
                                if (warranty['expiryDate'] != null)
                                  _kv('Expiry Date', warranty['expiryDate'].toString().substring(0, 10)),
                              ],
                            ),
                    ),
                    _sectionCard(
                      title: 'Payments & EMI',
                      icon: Icons.payments_outlined,
                      color: AppTheme.apricotAccent,
                      onAction: _openEmiDialog,
                      actionLabel: _paymentData == null ? 'Add EMI' : 'Update',
                      child: _paymentData == null
                          ? const Text(
                              'No EMI or payment plan recorded.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _kv('Method', (_paymentData!['paymentMethod'] ?? '').toString().replaceAll('_', ' ').toUpperCase()),
                                _kv('Provider', (_paymentData!['providerName'] ?? '—').toString()),
                                _kv('Outstanding', '₹${_paymentSummary?['outstandingBalance'] ?? 0}'),
                                if (installments.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  ...installments.take(6).map((inst) {
                                    final num = inst['installmentNumber'] ?? 0;
                                    final amt = inst['amount'] ?? 0;
                                    final status = (inst['status'] ?? 'pending').toString();
                                    final isPaid = status == 'paid';
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        'Instalment #$num • ₹$amt',
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color: isPaid ? AppTheme.emeraldActive : AppTheme.apricotAccent,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11,
                                        ),
                                      ),
                                      trailing: isPaid
                                          ? const Icon(Icons.check_circle, color: AppTheme.emeraldActive, size: 22)
                                          : TextButton(
                                              onPressed: () => _markInstallmentPaid(
                                                num is int ? num : int.parse(num.toString()),
                                              ),
                                              style: TextButton.styleFrom(
                                                foregroundColor: AppTheme.forestSpruce,
                                              ),
                                              child: const Text('Mark Paid'),
                                            ),
                                    );
                                  }),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _openCreateClaimDialog,
                      icon: const Icon(Icons.assignment_add),
                      label: const Text(
                        'Raise a Claim for this Product',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.apricotAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

