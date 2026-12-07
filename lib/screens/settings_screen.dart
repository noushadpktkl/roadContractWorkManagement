import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/settings_model.dart';
import '../utils/constants.dart';
import '../utils/input_formatters.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _db = DBHelper();
  final _tar = TextEditingController();
  final _cement = TextEditingController();
  final _metal = TextEditingController();
  final _interlock = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _db.getSettings();
    _tar.text = s.tarPerSqm.toString();
    _cement.text = s.cementPerSqm.toString();
    _metal.text = s.metalPerSqm.toString();
    _interlock.text = s.interlockPerSqm.toString();
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final s = AppSettings(
      tarPerSqm: double.tryParse(_tar.text) ?? 1,
      cementPerSqm: double.tryParse(_cement.text) ?? 1,
      metalPerSqm: double.tryParse(_metal.text) ?? 1,
      interlockPerSqm: double.tryParse(_interlock.text) ?? 1,
    );
    await _db.saveSettings(s);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textDark)),
          const SizedBox(height: 4),
          const Text('Unit calculation per 1 sqm (1m × 1m)', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 20),
          _field('Tar (per sqm)', _tar, 'kg'),
          const SizedBox(height: 14),
          _field('Cement (per sqm)', _cement, 'ചാക്ക് (sack)'),
          const SizedBox(height: 14),
          _field('Metal (per sqm)', _metal, 'ചട്ടി'),
          const SizedBox(height: 14),
          _field('Interlock (per sqm)', _interlock, 'പീസ് (piece)'),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, String hint) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [DecimalInputFormatter(decimalRange: 2)],
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: AppColors.bg,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}