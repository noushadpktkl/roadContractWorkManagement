import 'dart:io';
import 'package:flutter/material.dart';
import '../models/work.dart';
import '../utils/constants.dart';
import '../utils/units_helper.dart';

class WorkTile extends StatelessWidget {
  final Work work;
  final int index;
  final int totalWorkers;
  final int totalDays;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const WorkTile({
    super.key,
    required this.work,
    required this.index,
    required this.onTap,
    this.totalWorkers = 0,
    this.totalDays = 0,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final progress = work.estimatedUnits == 0
        ? 0.0
        : (work.actualUnits / work.estimatedUnits).clamp(0.0, 1.0);
    final units = UnitsHelper.decode(work.unitsData);

    // Create a material string: e.g. "Tar: 120kg" or "Cement: 8 ബാഗ്, Metal: 15 ചട്ടി"
    String materialStr = '';
    if (work.materialType == 'Tar') {
      materialStr = 'Tar: ${units['tar']?.toStringAsFixed(1) ?? 0} kg';
    } else if (work.materialType == 'Concrete') {
      materialStr =
      'Cement: ${units['cement']?.toStringAsFixed(1) ?? 0} ചാക്ക് | Metal: ${units['metal']?.toStringAsFixed(1) ?? 0} ചട്ടി';
    } else if (work.materialType == 'Interlock') {
      materialStr =
      'Interlock: ${units['interlock']?.toStringAsFixed(0) ?? 0} പീസ്';
    }

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 16,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with serial badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: work.imagePath != null && File(work.imagePath!).existsSync()
                      ? Image.file(File(work.imagePath!),
                      width: 70, height: 70, fit: BoxFit.cover)
                      : Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.construction,
                        color: AppColors.primary, size: 30),
                  ),
                ),
                // Serial Number Badge
                Positioned(
                  top: -6,
                  left: -6,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text('${index + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(work.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.textDark)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Statuses.colorFor(work.status).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(work.status,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Statuses.colorFor(work.status))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${work.length}m × ${work.width}m • ${work.workType}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 6),
                  Text(materialStr,
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),

                  // Summary Row: Days & Workers
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('$totalDays Days',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                      const SizedBox(width: 12),
                      const Icon(Icons.people_alt, size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('$totalWorkers Workers',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Progress bar (Estimated vs Actual)
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation(
                                Statuses.colorFor(work.status)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          '${work.actualUnits.toStringAsFixed(1)}/${work.estimatedUnits.toStringAsFixed(1)}',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}