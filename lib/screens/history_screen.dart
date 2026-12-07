import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../widgets/work_tile.dart';
import '../widgets/confirm_dialog.dart';
import '../utils/constants.dart';
import 'work_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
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
    final all = await _db.searchWorks(
      query: _searchCtrl.text,
      status: _statusFilter == 'All' ? null : _statusFilter,
      material: _materialFilter == 'All' ? null : _materialFilter,
    );
    final list = (_statusFilter == 'All' && _searchCtrl.text.isEmpty && _materialFilter == 'All')
        ? all.where((w) => w.status != 'Running').toList()
        : all.where((w) => w.status != 'Running').toList();
    setState(() {
      _works = list;
      _loading = false;
    });
  }

  Future<void> _confirmDelete(Work w) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete Work?',
      message: 'This will permanently delete "${w.name}" and all its daily logs.',
      confirmText: 'Delete',
    );
    if (!ok) return;
    await _db.deleteWork(w.id!);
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
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('History',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark)),
                SizedBox(height: 4),
                Text('Completed, hold & cancelled works',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
          // Search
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
                  hintText: 'Search history...',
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
          // Filters
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: ['All', ...Statuses.list].map((s) {
                final sel = _statusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s,
                        style: TextStyle(
                            fontSize: 12, color: sel ? Colors.white : AppColors.textDark)),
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
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _works.isEmpty
                ? const Center(
                child: Text('No history yet',
                    style: TextStyle(color: AppColors.textMuted)))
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
}