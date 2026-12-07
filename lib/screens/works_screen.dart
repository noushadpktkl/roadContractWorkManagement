import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../widgets/work_tile.dart';
import '../widgets/confirm_dialog.dart';
import '../utils/constants.dart';
import 'add_work_screen.dart';
import 'edit_work_screen.dart';
import 'work_detail_screen.dart';

class WorksScreen extends StatefulWidget {
  const WorksScreen({super.key});
  @override
  State<WorksScreen> createState() => _WorksScreenState();
}

class _WorksScreenState extends State<WorksScreen> {
  final Map<int, Map<String, int>> _workStats = {};
  final _db = DBHelper();
  List<Work> _works = [];
  bool _loading = true;

  final _searchCtrl = TextEditingController();
  String _statusFilter = 'All';
  String _materialFilter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_load);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await _db.searchWorks(
      query: _searchCtrl.text,
      status: _statusFilter == 'All' ? null : _statusFilter,
      material: _materialFilter == 'All' ? null : _materialFilter,
    );
    final visible = (_statusFilter == 'All' && _searchCtrl.text.isEmpty && _materialFilter == 'All')
        ? list.where((w) => w.status == 'Running').toList()
        : list;

    // Fetch stats for each work
    _workStats.clear();
    for (var w in visible) {
      final logs = await _db.getLogsForWork(w.id!);
      final totalW = logs.fold<int>(0, (a, b) => a + b.workersCount);
      _workStats[w.id!] = {'days': logs.length, 'workers': totalW};
    }

    setState(() {
      _works = visible;
      _loading = false;
    });
  }

  Future<void> _openAdd() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddWorkScreen()));
    _load();
  }

  Future<void> _openEdit(Work w) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditWorkScreen(work: w)),
    );
    if (changed == true) _load();
  }

  Future<void> _confirmDelete(Work w) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete Work?',
      message: 'This will permanently delete "${w.name}" and all its daily logs. This action cannot be undone.',
      confirmText: 'Delete',
    );
    if (!ok) return;
    await _db.deleteWork(w.id!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${w.name}" deleted')),
      );
    }
    _load();
  }

  void _showActions(Work w) {
    showModalBottomSheet(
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
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.visibility_rounded, color: AppColors.primary),
              title: const Text('View Details'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WorkDetailScreen(workId: w.id!)),
                ).then((_) => _load());
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: AppColors.accent),
              title: const Text('Edit Work'),
              onTap: () {
                Navigator.pop(context);
                _openEdit(w);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.cancelled),
              title: const Text('Delete Work', style: TextStyle(color: AppColors.cancelled)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(w);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Works',
                          style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark)),
                      SizedBox(height: 4),
                      Text('All active projects',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _openAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New'),
                ),
              ],
            ),
          ),
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3)),
                ],
              ),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Search by site name...',
                  hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      _load();
                    },
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          // Status filter
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                'All',
                ...Statuses.list,
              ].map((s) {
                final sel = _statusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    checkmarkColor: Colors.white,
                    label: Text(s, style: TextStyle(fontSize: 12,
                        color: sel ? Colors.white : AppColors.textDark)),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _statusFilter = s);
                      _load();
                    },
                    selectedColor: AppColors.primary,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                );
              }).toList(),
            ),
          ),
          // Material filter
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              children: ['All', ...Materials.list].map((m) {
                final sel = _materialFilter == m;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(m, style: TextStyle(fontSize: 12,
                        color: sel ? Colors.white : AppColors.textDark)),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _materialFilter = m);
                      _load();
                    },
                    selectedColor: AppColors.accent,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _works.isEmpty
                ? _empty()
                : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: _works.length,
                itemBuilder: (_, i) => GestureDetector(
                  onLongPress: () => _showActions(_works[i]),
                  child: WorkTile(
                    work: _works[i],
                    index: i,
                    totalDays: _workStats[_works[i].id!]?['days'] ?? 0,
                    totalWorkers: _workStats[_works[i].id!]?['workers'] ?? 0,
                    onLongPress: () => _showActions(_works[i]),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                WorkDetailScreen(workId: _works[i].id!)),
                      );
                      _load();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 70, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('No matching works',
              style: TextStyle(fontSize: 16, color: AppColors.textMuted)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              _searchCtrl.clear();
              setState(() {
                _statusFilter = 'All';
                _materialFilter = 'All';
              });
              _load();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Clear Filters'),
          ),
        ],
      ),
    );
  }
}