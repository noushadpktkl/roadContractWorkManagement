import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/db_helper.dart';
import '../models/work.dart';
import '../models/settings_model.dart';
import '../utils/constants.dart';
import '../utils/input_formatters.dart';
import '../utils/units_helper.dart';

class AddWorkScreen extends StatefulWidget {
  const AddWorkScreen({super.key});
  @override
  State<AddWorkScreen> createState() => _AddWorkScreenState();
}

class _AddWorkScreenState extends State<AddWorkScreen> {
  final _nameCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _widthCtrl = TextEditingController();
  final _workersCtrl = TextEditingController();
  final _tarCtrl = TextEditingController();
  final _cementCtrl = TextEditingController();
  final _metalCtrl = TextEditingController();
  final _interlockCtrl = TextEditingController();

  String _workType = WorkTypes.list.first;
  String _material = Materials.list.first;
  String? _imagePath;
  AppSettings _settings = AppSettings();

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _lengthCtrl.addListener(_recalc);
    _widthCtrl.addListener(_recalc);
  }

  Future<void> _loadSettings() async {
    final s = await DBHelper().getSettings();
    setState(() => _settings = s);
    _recalc();
  }

  void _recalc() {
    final l = double.tryParse(_lengthCtrl.text) ?? 0;
    final w = double.tryParse(_widthCtrl.text) ?? 0;
    final area = l * w;

    if (_material == 'Tar') {
      _tarCtrl.text = (area * _settings.tarPerSqm).toStringAsFixed(1);
    } else if (_material == 'Concrete') {
      _cementCtrl.text = (area * _settings.cementPerSqm).toStringAsFixed(1);
      _metalCtrl.text = (area * _settings.metalPerSqm).toStringAsFixed(1);
    } else if (_material == 'Interlock') {
      _interlockCtrl.text = (area * _settings.interlockPerSqm).toStringAsFixed(0);
    }
    setState(() {});
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (x == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final file = await File(x.path).copy(
        '${dir.path}/work_${DateTime.now().millisecondsSinceEpoch}${p.extension(x.path)}');
    setState(() => _imagePath = file.path);
  }

  Map<String, double> _collectUnits() {
    if (_material == 'Tar') {
      return {'tar': double.tryParse(_tarCtrl.text) ?? 0};
    } else if (_material == 'Concrete') {
      return {
        'cement': double.tryParse(_cementCtrl.text) ?? 0,
        'metal': double.tryParse(_metalCtrl.text) ?? 0,
      };
    } else {
      return {'interlock': double.tryParse(_interlockCtrl.text) ?? 0};
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _snack('Enter work site name');
      return;
    }
    final length = double.tryParse(_lengthCtrl.text) ?? 0;
    final width = double.tryParse(_widthCtrl.text) ?? 0;
    final workers = int.tryParse(_workersCtrl.text) ?? 0;

    final w = Work(
      name: _nameCtrl.text.trim(),
      length: length,
      width: width,
      workType: _workType,
      materialType: _material,
      imagePath: _imagePath,
      unitsData: UnitsHelper.encode(_collectUnits()),
      actualUnitsData: '{}',
      initialWorkers: workers,
      createdAt: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    await DBHelper().insertWork(w);
    if (mounted) {
      Navigator.pop(context);
      _snack('Work added successfully');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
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
                  const Text('Add New Work',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Photo
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: _imagePath != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.file(File(_imagePath!),
                            fit: BoxFit.cover, width: double.infinity),
                      )
                          : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_rounded,
                              size: 42, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          const Text('Add Photo (optional)',
                              style: TextStyle(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _label('Work Site Name'),
                  TextField(controller: _nameCtrl, decoration: _inputDec('e.g. Main Road Block A')),
                  const SizedBox(height: 16),
                  _label('Work Type'),
                  Wrap(
                    spacing: 8,
                    children: WorkTypes.list
                        .map((t) => ChoiceChip(
                      checkmarkColor: Colors.white,
                      label: Text(t),
                      selected: _workType == t,
                      onSelected: (_) => setState(() => _workType = t),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                          color: _workType == t ? Colors.white : AppColors.textDark),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  _label('Work Material'),
                  Wrap(
                    spacing: 8,
                    children: Materials.list
                        .map((m) => ChoiceChip(
                      label: Text(m),
                      selected: _material == m,
                      onSelected: (_) {
                        setState(() => _material = m);
                        _recalc();
                      },
                      selectedColor: AppColors.accent,
                      labelStyle: TextStyle(
                          color: _material == m ? Colors.white : AppColors.textDark),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _label('Length (m)'),
                          TextField(
                            controller: _lengthCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [DecimalInputFormatter(decimalRange: 2)],
                            decoration: _inputDec('0'),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _label('Width (m)'),
                          TextField(
                            controller: _widthCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [DecimalInputFormatter(decimalRange: 2)],
                            decoration: _inputDec('0'),
                          ),
                        ]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _label('Workers Count'),
                  TextField(
                    controller: _workersCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [IntegerInputFormatter()],
                    decoration: _inputDec('0'),
                  ),
                  const SizedBox(height: 16),
                  _materialUnitsCard(),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Create Work'),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _materialUnitsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text('Estimated Material Units',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Auto-calculated from your settings. Edit if needed.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 12),
          if (_material == 'Tar') _unitField('Tar', _tarCtrl, 'kg'),
          if (_material == 'Concrete') ...[
            _unitField('Cement', _cementCtrl, 'ചാക്ക്'),
            const SizedBox(height: 10),
            _unitField('Metal', _metalCtrl, 'ചട്ടി'),
          ],
          if (_material == 'Interlock') _unitField('Interlock', _interlockCtrl, 'പീസ്'),
        ],
      ),
    );
  }

  Widget _unitField(String label, TextEditingController ctrl, String unit) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [DecimalInputFormatter(decimalRange: 2)],
            decoration: _inputDec(label),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(unit,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t,
        style: const TextStyle(
            fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textDark)),
  );

  InputDecoration _inputDec(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}