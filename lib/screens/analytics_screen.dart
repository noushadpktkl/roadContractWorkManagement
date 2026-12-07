import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../models/daily_log.dart';
import '../utils/constants.dart';
import '../utils/units_helper.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final _db = DBHelper();
  bool _loading = true;
  int _filterIndex = 1; // 0 = Week, 1 = Month, 2 = Year

  // Data State
  List<Work> _allWorks = [];
  List<DailyLog> _filteredLogs = [];

  // Chart Data
  Map<int, int> _weeklyWorkerData = {}; // Day of week (1-7) -> workers
  Map<int, int> _monthlyWorkerData = {}; // Day of month (1-31) -> workers
  Map<String, double> _materialEst = {};
  Map<String, double> _materialActual = {};

  // Table Data
  List<MapEntry<Work, Map<String, int>>> _topWorks = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    _allWorks = await _db.getWorks();

    final now = DateTime.now();
    final allLogs = <DailyLog>[];

    // Fetch all logs (in a real app, you'd optimize this with a DB query)
    for (var w in _allWorks) {
      final wLogs = await _db.getLogsForWork(w.id!);
      allLogs.addAll(wLogs);
    }

    // Filter logs based on selected tab
    DateTime startDate;
    if (_filterIndex == 0) {
      startDate = now.subtract(Duration(days: now.weekday - 1)); // Start of week
    } else if (_filterIndex == 1) {
      startDate = DateTime(now.year, now.month, 1); // Start of month
    } else {
      startDate = DateTime(now.year, 1, 1); // Start of year
    }

    _filteredLogs = allLogs.where((log) {
      final d = DateTime.parse(log.date);
      return d.isAfter(startDate) || d.isAtSameMomentAs(startDate);
    }).toList();

    _calculateCharts();

    setState(() => _loading = false);
  }

  void _calculateCharts() {
    _weeklyWorkerData.clear();
    _monthlyWorkerData.clear();
    _materialEst.clear();
    _materialActual.clear();
    final workStats = <Work, Map<String, int>>{};

    // 1. Chart Data
    for (var log in _filteredLogs) {
      final d = DateTime.parse(log.date);

      // Weekly data
      if (_filterIndex == 0) {
        _weeklyWorkerData[d.weekday] = (_weeklyWorkerData[d.weekday] ?? 0) + log.workersCount;
      }

      // Monthly data
      if (_filterIndex == 1) {
        _monthlyWorkerData[d.day] = (_monthlyWorkerData[d.day] ?? 0) + log.workersCount;
      }

      // Top Works Data
      final w = _allWorks.firstWhere((w) => w.id == log.workId, orElse: () => _allWorks.first);
      workStats.putIfAbsent(w, () => {'days': 0, 'workers': 0});
      workStats[w]!['days'] = workStats[w]!['days']! + 1;
      workStats[w]!['workers'] = workStats[w]!['workers']! + log.workersCount;
    }

    // 2. Materials Data (Sum of all works in this filter)
    for (var w in _allWorks) {
      if (!workStats.containsKey(w)) continue; // Only include works that were active in this timeframe

      final est = UnitsHelper.decode(w.unitsData);
      final act = UnitsHelper.decode(w.actualUnitsData);

      est.forEach((k, v) => _materialEst[k] = (_materialEst[k] ?? 0) + v);
      act.forEach((k, v) => _materialActual[k] = (_materialActual[k] ?? 0) + v);
    }

    // Sort top works
    _topWorks = workStats.entries.toList()..sort((a, b) => b.value['workers']!.compareTo(a.value['workers']!));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Detailed Reports', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tabs
            Row(
              children: [
                _tab('This Week', 0),
                const SizedBox(width: 8),
                _tab('This Month', 1),
                const SizedBox(width: 8),
                _tab('This Year', 2),
              ],
            ),
            const SizedBox(height: 24),

            // Chart 1: Worker Productivity
            _buildCard(
              title: 'Worker Productivity',
              subtitle: 'Total workers deployed over time',
              child: SizedBox(
                height: 220,
                child: _filterIndex == 0
                    ? _buildWeeklyWorkerChart()
                    : _buildMonthlyWorkerChart(),
              ),
            ),
            const SizedBox(height: 16),

            // Chart 2: Material Usage
            _buildCard(
              title: 'Material Usage (Est vs Actual)',
              subtitle: 'Comparing estimated materials to actual used',
              child: _materialEst.isEmpty
                  ? const Center(child: Text('No materials used yet', style: TextStyle(color: AppColors.textMuted)))
                  : SizedBox(
                height: 250,
                child: _buildMaterialChart(),
              ),
            ),
            const SizedBox(height: 16),

            // Top Works List
            _buildCard(
              title: 'Top Works (by Workers)',
              subtitle: 'Highest resource consumption',
              child: _topWorks.isEmpty
                  ? const Center(child: Text('No data for this period'))
                  : Column(
                children: _topWorks.take(5).map((entry) {
                  final w = entry.key;
                  final stats = entry.value;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.construction, color: AppColors.primary),
                    ),
                    title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text('${stats['days']} Days • ${stats['workers']} Workers', style: const TextStyle(fontSize: 12)),
                    trailing: Text('${stats['workers']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 16)),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, int index) {
    final isSelected = _filterIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _filterIndex = index);
          _loadData();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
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

  Widget _buildCard({required String title, required String subtitle, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildWeeklyWorkerChart() {
    if (_weeklyWorkerData.isEmpty) return const Center(child: Text('No data for this week'));

    List<BarChartGroupData> bars = [];
    double maxY = 0;
    for (int i = 1; i <= 7; i++) {
      final val = _weeklyWorkerData[i] ?? 0;
      if (val > maxY) maxY = val.toDouble();
      bars.add(BarChartGroupData(x: i, barRods: [
        BarChartRodData(
          toY: val.toDouble(),
          color: AppColors.primary,
          width: 14,
          borderRadius: BorderRadius.circular(4),
        )
      ]));
    }

    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 10 : maxY * 1.2,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              const days = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
              return Text(days[value.toInt()], style: const TextStyle(fontSize: 10, color: AppColors.textMuted));
            },
          )),
        ),
        barGroups: bars,
      ),
    );
  }

  Widget _buildMonthlyWorkerChart() {
    if (_monthlyWorkerData.isEmpty) return const Center(child: Text('No data for this month'));

    List<BarChartGroupData> bars = [];
    double maxY = 0;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    // Show a bar for every 5th day to keep it clean
    for (int i = 1; i <= daysInMonth; i++) {
      final val = _monthlyWorkerData[i] ?? 0;
      if (val > maxY) maxY = val.toDouble();

      bars.add(BarChartGroupData(x: i, barRods: [
        BarChartRodData(
          toY: val.toDouble(),
          color: AppColors.running,
          width: 4,
          borderRadius: BorderRadius.circular(2),
        )
      ]));
    }

    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 10 : maxY * 1.2,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            interval: 5,
            getTitlesWidget: (value, meta) {
              return Text(value.toInt().toString(), style: const TextStyle(fontSize: 10, color: AppColors.textMuted));
            },
          )),
        ),
        barGroups: bars,
      ),
    );
  }

  Widget _buildMaterialChart() {
    // We want to group Tar, Cement, Metal, Interlock
    final keys = ['tar', 'cement', 'metal', 'interlock'];
    final labels = ['Tar (kg)', 'Cement', 'Metal', 'Interlock'];

    List<BarChartGroupData> bars = [];
    double maxY = 0;

    for (int i = 0; i < keys.length; i++) {
      final est = _materialEst[keys[i]] ?? 0;
      final act = _materialActual[keys[i]] ?? 0;
      if (est > maxY) maxY = est;
      if (act > maxY) maxY = act;

      bars.add(BarChartGroupData(x: i, barRods: [
        BarChartRodData(
          toY: est,
          color: AppColors.primary.withOpacity(0.3),
          width: 10,
          borderRadius: BorderRadius.circular(4),
        ),
        BarChartRodData(
          toY: act,
          color: AppColors.primary,
          width: 10,
          borderRadius: BorderRadius.circular(4),
        ),
      ]));
    }

    return Column(
      children: [
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot('Estimated', AppColors.primary.withOpacity(0.3)),
            const SizedBox(width: 16),
            _legendDot('Actual', AppColors.primary),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: BarChart(
            BarChartData(
              maxY: maxY == 0 ? 10 : maxY * 1.2,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(labels[value.toInt()], style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                    );
                  },
                )),
              ),
              barGroups: bars,
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textDark)),
      ],
    );
  }
}