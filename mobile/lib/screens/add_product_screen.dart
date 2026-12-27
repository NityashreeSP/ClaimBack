import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AddProductScreen extends StatefulWidget {
  final Map<String, dynamic>? product;

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController(text: 'Electronics');
  final _sellerCtrl = TextEditingController();
  final _shopLocationCtrl = TextEditingController();
  final _orderIdCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _picker = ImagePicker();

  String _purchaseType = 'online';
  DateTime _purchaseDate = DateTime.now();
  DateTime? _deliveryDate;
  String _billImageUrl = '';
  Uint8List? _localBillBytes;
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) {
      _nameCtrl.text = (p['productName'] ?? '').toString();
      _brandCtrl.text = (p['brand'] ?? '').toString();
      _categoryCtrl.text = (p['category'] ?? 'Electronics').toString();
      _purchaseType = (p['purchaseType'] ?? 'online').toString();
      _sellerCtrl.text = (p['sellerName'] ?? '').toString();
      _shopLocationCtrl.text = (p['shopLocation'] ?? '').toString();
      _orderIdCtrl.text = (p['orderId'] ?? '').toString();
      _priceCtrl.text = (p['price'] ?? '').toString();
      _notesCtrl.text = (p['notes'] ?? '').toString();
      _billImageUrl = (p['billImageUrl'] ?? p['invoiceUrl'] ?? p['billImage'] ?? '').toString();

      final pDate = (p['purchaseDate'] ?? '').toString();
      if (pDate.isNotEmpty) {
        _purchaseDate = DateTime.tryParse(pDate) ?? DateTime.now();
      }
      final dDate = (p['deliveryDate'] ?? '').toString();
      if (dDate.isNotEmpty) {
        _deliveryDate = DateTime.tryParse(dDate);
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _categoryCtrl.dispose();
    _sellerCtrl.dispose();
    _shopLocationCtrl.dispose();
    _orderIdCtrl.dispose();
    _priceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate({required bool isPurchase}) async {
    final initial = isPurchase ? _purchaseDate : (_deliveryDate ?? _purchaseDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.forestSpruce,
                  onPrimary: Colors.white,
                  surface: AppTheme.cardSurface,
                  onSurface: AppTheme.textPrimary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      if (isPurchase) {
        _purchaseDate = picked;
      } else {
        _deliveryDate = picked;
      }
    });
  }

  Future<void> _pickBillImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final mimeType = picked.mimeType ?? 'image/jpeg';
      final dataUrl = 'data:$mimeType;base64,${base64Encode(bytes)}';
      if (!mounted) return;
      setState(() {
        _localBillBytes = bytes;
        _billImageUrl = dataUrl;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pick bill image: $e'),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    }
  }

  void _removeBillImage() {
    setState(() {
      _localBillBytes = null;
      _billImageUrl = '';
    });
  }

  ImageProvider? _resolveBillImage() {
    if (_localBillBytes != null) {
      return MemoryImage(_localBillBytes!);
    }
    if (_billImageUrl.startsWith('data:image')) {
      try {
        return MemoryImage(base64Decode(_billImageUrl.split(',').last));
      } catch (_) {
        return null;
      }
    }
    if (_billImageUrl.isNotEmpty) {
      return NetworkImage(_billImageUrl);
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final body = {
        'productName': _nameCtrl.text.trim(),
        'brand': _brandCtrl.text.trim(),
        'category': _categoryCtrl.text.trim(),
        'purchaseType': _purchaseType,
        'sellerName': _sellerCtrl.text.trim(),
        'shopLocation': _shopLocationCtrl.text.trim(),
        'orderId': _orderIdCtrl.text.trim(),
        'purchaseDate': _formatDate(_purchaseDate),
        if (_deliveryDate != null) 'deliveryDate': _formatDate(_deliveryDate!),
        'price': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'notes': _notesCtrl.text.trim(),
        'billImageUrl': _billImageUrl,
      };

      if (_isEditing) {
        final id = widget.product!['_id'];
        await ApiService.put('/products/$id', body);
      } else {
        await ApiService.post('/products', body);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Product updated!' : 'Product added successfully!'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20, color: AppTheme.forestSpruce),
      filled: true,
      fillColor: AppTheme.sageBackground.withValues(alpha: 0.45),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4E0DC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4E0DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.forestSpruce, width: 1.5),
      ),
    );
  }

  Widget _responsivePair(Widget left, Widget right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 500) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Expanded(child: right),
            ],
          );
        }
        return Column(
          children: [
            left,
            const SizedBox(height: 14),
            right,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final billImage = _resolveBillImage();

    return Scaffold(
      backgroundColor: AppTheme.sageBackground,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Product' : 'Add Product',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.forestDark, AppTheme.forestSpruce],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFDCE6E2)),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.forestDark.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameCtrl,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: _inputDeco('Product Name *', Icons.shopping_bag_outlined),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    _responsivePair(
                      TextFormField(
                        controller: _brandCtrl,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Brand *', Icons.branding_watermark_outlined),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: _categoryCtrl,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Category', Icons.category_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _responsivePair(
                      DropdownButtonFormField<String>(
                        initialValue: _purchaseType,
                        dropdownColor: AppTheme.cardSurface,
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15),
                        decoration: _inputDeco('Purchase Type', Icons.storefront_outlined),
                        items: const [
                          DropdownMenuItem(value: 'online', child: Text('Online')),
                          DropdownMenuItem(value: 'offline', child: Text('Offline')),
                        ],
                        onChanged: (v) => setState(() => _purchaseType = v ?? 'online'),
                      ),
                      TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Price (₹) *', Icons.currency_rupee),
                        validator: (v) => (v == null || double.tryParse(v.trim()) == null)
                            ? 'Enter valid price'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _responsivePair(
                      TextFormField(
                        controller: _sellerCtrl,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Seller Name *', Icons.store_outlined),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: _orderIdCtrl,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Order ID', Icons.receipt_long_outlined),
                      ),
                    ),
                    if (_purchaseType == 'offline') ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _shopLocationCtrl,
                        style: const TextStyle(color: AppTheme.textPrimary),
                        decoration: _inputDeco('Shop Location', Icons.location_on_outlined),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _responsivePair(
                      InkWell(
                        onTap: () => _pickDate(isPurchase: true),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: _inputDeco('Purchase Date', Icons.calendar_today_outlined),
                          child: Text(
                            _formatDate(_purchaseDate),
                            style: const TextStyle(color: AppTheme.textPrimary),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _pickDate(isPurchase: false),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration:
                              _inputDeco('Delivery Date (optional)', Icons.local_shipping_outlined),
                          child: Text(
                            _deliveryDate == null ? 'Select date' : _formatDate(_deliveryDate!),
                            style: TextStyle(
                              color: _deliveryDate == null
                                  ? AppTheme.textSecondary
                                  : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: _inputDeco('Notes (optional)', Icons.notes_outlined),
                    ),
                    const SizedBox(height: 16),

                    // Bill / Receipt Image Picker
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.sageBackground.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD4E0DC)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.receipt_outlined,
                                size: 20,
                                color: AppTheme.forestSpruce,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Bill / Invoice Image (optional)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              if (billImage != null)
                                TextButton.icon(
                                  onPressed: _removeBillImage,
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: const Text('Remove'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.apricotAccent,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (billImage != null) ...[
                            Container(
  constraints: const BoxConstraints(maxHeight: 360),
  width: double.infinity,
  decoration: BoxDecoration(
    color: Colors.black.withValues(alpha: 0.04),
    borderRadius: BorderRadius.circular(10),
  ),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Image(
      image: billImage,
      fit: BoxFit.contain,
    ),
  ),
),
                            const SizedBox(height: 10),
                          ],
                          OutlinedButton.icon(
                            onPressed: _pickBillImage,
                            icon: const Icon(Icons.upload_file_outlined, size: 18),
                            label: Text(billImage == null ? 'Upload Bill Image' : 'Change Bill Image'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.forestSpruce,
                              side: const BorderSide(color: AppTheme.forestSpruce),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check),
                      label: Text(
                        _saving ? 'Saving...' : (_isEditing ? 'Update Product' : 'Save Product'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.apricotAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
