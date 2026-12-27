import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ClaimsScreen extends StatefulWidget {
  const ClaimsScreen({super.key});

  @override
  State<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends State<ClaimsScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _claims = [];
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadClaims();
  }

  Future<void> _loadClaims() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.get('/claims');
      if (!mounted) return;
      final list = data['claims'] ?? data['data'] ?? [];
      setState(() {
        _claims = list is List ? list : [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'resolved':
      case 'completed':
        return AppTheme.emeraldActive;
      case 'rejected':
      case 'closed':
        return const Color(0xFFC94A3A);
      case 'in_progress':
      case 'pending':
      case 'created':
        return AppTheme.apricotAccent;
      default:
        return AppTheme.forestSpruce;
    }
  }

  Future<void> _openEditClaimDialog(Map<String, dynamic> claim) async {
    final claimId = (claim['_id'] ?? '').toString();
    if (claimId.isEmpty) return;

    const allowedStatuses = [
      'created',
      'pending',
      'in_progress',
      'approved',
      'resolved',
      'rejected',
    ];

    final currentStatus = (claim['status'] ?? 'created').toString().toLowerCase();
    String selectedStatus = allowedStatuses.contains(currentStatus) ? currentStatus : 'created';
    final noteCtrl = TextEditingController();
    final outcomeCtrl = TextEditingController(text: (claim['outcome'] ?? '').toString());

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Update Claim Status',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'created', child: Text('Created')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                    DropdownMenuItem(value: 'approved', child: Text('Approved')),
                    DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                    DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedStatus = v ?? selectedStatus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Update Note (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: outcomeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Outcome (optional)',
                  ),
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
                try {
                  await ApiService.put('/claims/$claimId', {
                    'status': selectedStatus,
                    if (noteCtrl.text.trim().isNotEmpty) 'note': noteCtrl.text.trim(),
                    if (outcomeCtrl.text.trim().isNotEmpty) 'outcome': outcomeCtrl.text.trim(),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    noteCtrl.dispose();
    outcomeCtrl.dispose();

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Claim status updated!'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
      await _loadClaims();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _claims.where((c) {
      if (_filterStatus == 'all') return true;
      final status = (c['status'] ?? '').toString().toLowerCase();
      return status == _filterStatus;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.sageBackground,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    const Text(
                      'All Claims',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.forestSpruce.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${filtered.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.forestSpruce,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD4E0DC)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filterStatus,
                          dropdownColor: AppTheme.cardSurface,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.forestSpruce),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'created', child: Text('Created')),
                            DropdownMenuItem(value: 'pending', child: Text('Pending')),
                            DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                            DropdownMenuItem(value: 'approved', child: Text('Approved')),
                            DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                            DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                          ],
                          onChanged: (v) => setState(() => _filterStatus = v ?? 'all'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppTheme.forestDark),
                      tooltip: 'Refresh',
                      onPressed: _loadClaims,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.forestSpruce),
                      )
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error_outline, color: AppTheme.apricotAccent, size: 40),
                                  const SizedBox(height: 12),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: AppTheme.textPrimary),
                                  ),
                                  const SizedBox(height: 14),
                                  ElevatedButton(onPressed: _loadClaims, child: const Text('Retry')),
                                ],
                              ),
                            ),
                          )
                        : filtered.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.assignment_outlined,
                                        size: 48,
                                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
                                      ),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'No claims found.',
                                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : RefreshIndicator(
                                color: AppTheme.forestSpruce,
                                onRefresh: _loadClaims,
                                child: ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final c = filtered[index] as Map<String, dynamic>;
                                    final type = (c['claimType'] ?? c['type'] ?? 'Claim').toString();
                                    final status = (c['status'] ?? 'created').toString();
                                    final reason = (c['issueDescription'] ?? c['reason'] ?? c['description'] ?? '').toString();
                                    final productObj = c['product'];
                                    final productName = productObj is Map
                                        ? (productObj['productName'] ?? 'Product').toString()
                                        : (c['productName'] ?? 'Product').toString();
                                    final rawDate = (c['createdAt'] ?? '').toString();
                                    final dateStr = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
                                    final color = _statusColor(status);

                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: AppTheme.cardSurface,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: const Color(0xFFDCE6E2)),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.forestDark.withValues(alpha: 0.03),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: ListTile(
                                          onTap: () => _openEditClaimDialog(c),
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          leading: Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: color.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Icon(Icons.assignment_outlined, color: color, size: 20),
                                          ),
                                          title: Text(
                                            '$productName • ${type.toUpperCase()}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          subtitle: Text(
                                            reason.isNotEmpty ? '$reason\n$dateStr' : dateStr,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                          isThreeLine: reason.isNotEmpty,
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  status.replaceAll('_', ' ').toUpperCase(),
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: color,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(Icons.edit_outlined, size: 18, color: AppTheme.forestSpruce),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFC94A3A)),
                                                tooltip: 'Delete Claim',
                                                onPressed: () async {
                                                  final claimId = (c['_id'] ?? '').toString();
                                                  if (claimId.isEmpty) return;
                                                  final ok = await showDialog<bool>(
                                                    context: context,
                                                    builder: (ctx) => AlertDialog(
                                                      backgroundColor: AppTheme.cardSurface,
                                                      title: const Text('Delete Claim?'),
                                                      content: const Text('This claim will be permanently removed.'),
                                                      actions: [
                                                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                        ElevatedButton(
                                                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC94A3A)),
                                                          onPressed: () => Navigator.pop(ctx, true),
                                                          child: const Text('Delete'),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                  if (ok == true) {
                                                    await ApiService.delete('/claims/$claimId');
                                                    await _loadClaims();
                                                  }
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

