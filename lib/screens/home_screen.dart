import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../models/daily_log.dart';
import '../widgets/overview_card.dart';
import '../utils/constants.dart';
import 'analytics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DBHelper();
  List<Work> _runningWorks = [];
  List<DailyLog> _selectedDateLogs = [];
  Map<int, Work> _workMap = {};
  bool _loading = true;

  // Date filter state
  late DateTime _selectedDate;

  // Overview Stats
  int _totalMonthWorkers = 0;
  int _totalYearWorkers = 0;
  int _totalTodayWorkers = 0;
  int _totalRunningWorks = 0;
  int _totalWorksOverall = 0;

  // Overview Stats (Days / Workers)
  int _todayDays = 0;
  int _todayWorkers = 0;

  int _monthDays = 0;
  int _monthWorkers = 0;

  int _yearDays = 0;
  int _yearWorkers = 0;


  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final running = await _db.getRunningWorks();
    _totalRunningWorks = running.length;

    final logs = await _db.getLogsForDate(DateFormat('yyyy-MM-dd').format(_selectedDate));
    final map = {for (var w in running) w.id!: w};

    final allWorks = await _db.getWorks();
    _totalWorksOverall = allWorks.length;

    // Sets to track unique days
    final Set<String> todayDaysSet = {};
    final Set<String> monthDaysSet = {};
    final Set<String> yearDaysSet = {};

    int tWorkers = 0, mWorkers = 0, yWorkers = 0;
    final now = DateTime.now();

    for (var w in allWorks) {
      final wLogs = await _db.getLogsForWork(w.id!);
      for (var log in wLogs) {
        final d = DateTime.parse(log.date);
        final dateStr = log.date;

        // Year logic
        if (d.year == now.year) {
          yWorkers += log.workersCount;
          yearDaysSet.add(dateStr);
        }

        // Month logic
        if (d.year == now.year && d.month == now.month) {
          mWorkers += log.workersCount;
          monthDaysSet.add(dateStr);
        }

        // Today logic
        if (d.year == now.year && d.month == now.month && d.day == now.day) {
          tWorkers += log.workersCount;
          todayDaysSet.add(dateStr);
        }
      }
    }

    setState(() {
      _runningWorks = running;
      _selectedDateLogs = logs;
      _workMap = map;

      _todayDays = todayDaysSet.length;
      _todayWorkers = tWorkers;

      _monthDays = monthDaysSet.length;
      _monthWorkers = mWorkers;

      _yearDays = yearDaysSet.length;
      _yearWorkers = yWorkers;

      _loading = false;
    });
  }
  void _changeDate(DateTime date) {
    setState(() => _selectedDate = date);
    _load();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) _changeDate(picked);
  }

  Future<void> _manageLog() async {
    if (_runningWorks.isEmpty) {
      _snack('No running works to log.');
      return;
    }

    Work? selected;
    final workerCtrl = TextEditingController();
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 20),
                Text("Log Work for ${DateFormat('MMM dd').format(_selectedDate)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                const Text('Select Work', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Work>(
                      value: selected,
                      isExpanded: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      hint: const Text('Choose running work'),
                      items: _runningWorks.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
                      onChanged: (v) {
                        setSt(() {
                          selected = v;
                          workerCtrl.text = v?.initialWorkers.toString() ?? '';
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Workers Count', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                TextField(
                  controller: workerCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'Enter number of workers',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final n = int.tryParse(workerCtrl.text) ?? 0;
                      if (selected == null || n <= 0) return;
                      await _db.insertLog(DailyLog(workId: selected!.id!, date: dateStr, workersCount: n));
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                    },
                    child: const Text('Save Log'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      }),
    );
  }

  Future<void> _deleteLog(DailyLog log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Log?'),
        content: const Text('This will remove the worker count for this day.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove', style: TextStyle(color: AppColors.cancelled))),
        ],
      ),
    );
    if (ok == true) {
      await _db.deleteLog(log.id!);
      _load();
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dashboard', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                      SizedBox(height: 4),
                      Text("Overview & Daily Logs", style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.construction, color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // --- NEW OVERVIEW SECTION ---

// Card 1: Works Overview (Running / Total)
            OverviewCard(
              label: 'Works Overview',
              value: '',
              icon: Icons.folder_copy_rounded,
              color: AppColors.primary,
              customChild: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$_totalRunningWorks',
                      style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.running)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6, left: 4),
                    child: Text(' / $_totalWorksOverall',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted)),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('running / total',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

// Card 2: Workers & Days Overview (Today / Month / Year)
            OverviewCard(
              label: 'Work Days / Workers',
              value: '',
              icon: Icons.people_alt_rounded,
              color: AppColors.accent,
              customChild: Row(
                children: [
                  Expanded(
                    child: _fractionStat('Today', _todayDays, _todayWorkers, AppColors.accent),
                  ),
                  Container(width: 1, height: 40, color: Colors.grey.shade200),
                  Expanded(
                    child: _fractionStat('Month', _monthDays, _monthWorkers, AppColors.running),
                  ),
                  Container(width: 1, height: 40, color: Colors.grey.shade200),
                  Expanded(
                    child: _fractionStat('Year', _yearDays, _yearWorkers, AppColors.completed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Date Filter
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Select Date', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_month, size: 18), label: const Text('Pick Date')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _dateChip('Yesterday', DateTime.now().subtract(const Duration(days: 1))),
                const SizedBox(width: 8),
                _dateChip('Today', DateTime.now()),
                const SizedBox(width: 8),
                _dateChip('Tomorrow', DateTime.now().add(const Duration(days: 1))),
              ],
            ),
            const SizedBox(height: 20),

            // Logs List
            Row(
              children: [
                Text(DateFormat('MMM dd, EEEE').format(_selectedDate), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _manageLog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Log'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_selectedDateLogs.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    Icon(Icons.event_note_outlined, size: 40, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text('No logs for ${DateFormat('MMM dd').format(_selectedDate)}', style: const TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              )
            else
              ..._selectedDateLogs.map((log) {
                final w = _workMap[log.workId];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.people_alt_rounded, color: AppColors.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w?.name ?? 'Unknown Work', style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${w?.materialType ?? ''} • ${w?.workType ?? ''}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Text('${log.workersCount} 👷', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () => _deleteLog(log),
                            child: const Icon(Icons.delete_outline, size: 18, color: AppColors.cancelled),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),

            const SizedBox(height: 24),
            // Analytics Report Card
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnalyticsScreen())),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.analytics_rounded, color: Colors.white, size: 40),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('View Detailed Reports', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Graphs, Material Usage & Comparisons', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fractionStat(String label, int days, int workers, Color color) {
    return Column(
      children: [
        // 1/15 format
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(days.toString(),
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            const Padding(
              padding: EdgeInsets.only(bottom: 3, left: 2, right: 2),
              child: Text('/',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted)),
            ),
            Text(workers.toString(),
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }
  Widget _dateChip(String label, DateTime date) {
    final isSelected = DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(_selectedDate);
    return Expanded(
      child: GestureDetector(
        onTap: () => _changeDate(date),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade300),
          ),
          child: Center(
            child: Text(label, style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textDark,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            )),
          ),
        ),
      ),
    );
  }
}