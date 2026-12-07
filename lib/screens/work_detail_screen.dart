import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../models/daily_log.dart';
import '../utils/constants.dart';
import '../utils/input_formatters.dart';
import '../utils/units_helper.dart';
import '../utils/pdf_service.dart';
import '../widgets/confirm_dialog.dart';
import 'edit_work_screen.dart';

class WorkDetailScreen extends StatefulWidget {
  final int workId;
  const WorkDetailScreen({super.key, required this.workId});
  @override
  State<WorkDetailScreen> createState() => _WorkDetailScreenState();
}

class _WorkDetailScreenState extends State<WorkDetailScreen> {
  final _db = DBHelper();
  Work? _work;
  List<DailyLog> _logs = [];
  bool _loading = true;

  // Controllers for actual-used units (one per active key)
  final Map<String, TextEditingController> _actualCtrls = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _actualCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final w = await _db.getWork(widget.workId);
    final logs = await _db.getLogsForWork(widget.workId);
    if (w != null) {
      final actual = UnitsHelper.decode(w.actualUnitsData);
      final keys = UnitsHelper.keysFor(w.materialType);
      for (final k in keys) {
        _actualCtrls.putIfAbsent(
          k,
              () => TextEditingController(text: (actual[k] ?? 0).toStringAsFixed(1)),
        );
        _actualCtrls[k]!.text = (actual[k] ?? 0).toStringAsFixed(1);
      }
    }
    setState(() {
      _work = w;
      _logs = logs;
      _loading = false;
    });
  }

  Future<void> _changeStatus() async {
    if (_work == null) return;
    final status = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Change Status',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ...Statuses.list.map((s) => ListTile(
              leading: Icon(Icons.circle, color: Statuses.colorFor(s), size: 14),
              title: Text(s),
              trailing: _work!.status == s ? const Icon(Icons.check, size: 18) : null,
              onTap: () => Navigator.pop(context, s),
            )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (status != null) {
      _work!.status = status;
      await _db.updateWork(_work!);
      _load();
    }
  }

  Future<void> _saveActual() async {
    if (_work == null) return;
    final map = <String, double>{};
    for (final k in UnitsHelper.keysFor(_work!.materialType)) {
      map[k] = double.tryParse(_actualCtrls[k]?.text ?? '0') ?? 0;
    }
    _work!.actualUnitsData = UnitsHelper.encode(map);
    await _db.updateWork(_work!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Actual units updated')),
      );
    }
    _load();
  }

  Future<void> _editWork() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditWorkScreen(work: _work!)),
    );
    if (changed == true) _load();
  }

  Future<void> _deleteWork() async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete Work?',
      message: 'This will permanently delete "${_work!.name}" and all its daily logs.',
      confirmText: 'Delete',
    );
    if (!ok) return;
    await _db.deleteWork(_work!.id!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_work == null) return const Scaffold(body: Center(child: Text('Work not found')));
    final w = _work!;

    final totalWorkers = _logs.fold<int>(0, (a, b) => a + b.workersCount);
    final totalDays = _logs.length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.arrow_back, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(w.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  GestureDetector(
                    onTap: _editWork,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: AppColors.accent, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.edit, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _deleteWork,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: AppColors.cancelled, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => PdfService.shareWorkToWhatsApp(w, _logs),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: const Color(0xFF25D366),
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.share, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Image
                  if (w.imagePath != null && File(w.imagePath!).existsSync())
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.file(File(w.imagePath!),
                          height: 180, width: double.infinity, fit: BoxFit.cover),
                    )
                  else
                    Container(
                      height: 140,
                      decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(18)),
                      child: const Center(
                          child: Icon(Icons.construction, size: 60, color: AppColors.primary)),
                    ),
                  const SizedBox(height: 16),

                  // Status + change
                  Row(
                    children: [
                      Container(
                        padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: Statuses.colorFor(w.status).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(w.status,
                            style: TextStyle(
                                color: Statuses.colorFor(w.status),
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _changeStatus,
                        icon: const Icon(Icons.swap_horiz, size: 18),
                        label: const Text('Change Status'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _infoCard(w),
                  const SizedBox(height: 16),
                  _materialCard(w),
                  const SizedBox(height: 16),
                  _summaryCard(w, totalDays, totalWorkers),
                  const SizedBox(height: 20),

                  const Text('Work History',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_logs.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: const Center(
                        child: Text('No daily logs yet',
                            style: TextStyle(color: AppColors.textMuted)),
                      ),
                    )
                  else
                    ..._logs.map((log) {
                      final date = DateTime.parse(log.date);
                      final day = DateFormat('dd/MM/yyyy').format(date);
                      final weekday = DateFormat('EEEE').format(date);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: AppColors.accent.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.calendar_today_rounded,
                                  size: 18, color: AppColors.accent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('$day - $weekday',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                            Text('${log.workersCount} 👷',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(Work w) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          _row('Work Type', w.workType),
          _row('Length', '${w.length} m'),
          _row('Width', '${w.width} m'),
          _row('Area', '${(w.length * w.width).toStringAsFixed(2)} sqm'),
          _row('Initial Workers', '${w.initialWorkers}'),
          _row('Created', w.createdAt),
        ],
      ),
    );
  }

  /// Per-material units card: estimated (read-only) + actual (editable)
  Widget _materialCard(Work w) {
    final estimated = UnitsHelper.decode(w.unitsData);
    final actual = UnitsHelper.decode(w.actualUnitsData);
    final keys = UnitsHelper.keysFor(w.materialType);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primary.withOpacity(0.85)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('${w.materialType} — Units',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 14),

          // Header row
          Row(
            children: [
              const Expanded(
                flex: 3,
                child: Text('Unit', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ),
              Expanded(
                flex: 2,
                child: Text('Estimated',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: Text('Actual Used',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          ...keys.map((k) {
            final label = UnitsHelper.label(k);
            final unit = UnitsHelper.unitName(k);
            final est = estimated[k] ?? 0;
            final act = actual[k] ?? 0;
            final diff = act - est;
            final diffColor = diff.abs() < 0.01
                ? Colors.white
                : (diff > 0 ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC));

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13)),
                            Text(unit,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(est.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _actualCtrls[k],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [DecimalInputFormatter(decimalRange: 2)],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.15),
                            isDense: true,
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text('Difference: ',
                          style: TextStyle(color: Colors.white60, fontSize: 11)),
                      Text(
                        '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} $unit',
                        style: TextStyle(
                            color: diffColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveActual,
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Save Actual Units'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(Work w, int days, int workers) {
    final estimated = UnitsHelper.decode(w.unitsData);
    final actual = UnitsHelper.decode(w.actualUnitsData);
    final estTotal = estimated.values.fold<double>(0, (a, b) => a + b);
    final actTotal = actual.values.fold<double>(0, (a, b) => a + b);
    final diff = actTotal - estTotal;
    final diffColor = diff > 0 ? AppColors.cancelled : AppColors.completed;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Summary',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _miniStat('$days', 'Days Worked')),
              Expanded(child: _miniStat('$workers', 'Total Workers')),
              Expanded(
                child: _miniStat(
                  '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}',
                  'Units Diff',
                  color: diffColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String v, String l, {Color? color}) => Column(
    children: [
      Text(v,
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: color ?? AppColors.textDark)),
      Text(l, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
    ],
  );

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Text(k, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
        const Spacer(),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    ),
  );
}