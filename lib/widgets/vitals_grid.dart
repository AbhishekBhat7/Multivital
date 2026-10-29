import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/strings.dart';
import 'vital_tile.dart';

class VitalsGrid extends StatelessWidget {
  final List<String> vitals;

  const VitalsGrid({super.key, required this.vitals});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.1,
          children: List.generate(6, (i) {
            return VitalTile(
              label: AppStrings.vitalLabels[i],
              value: vitals[i],
              unit: AppStrings.vitalUnits[i],
              color: AppColors.vitalTileColor,
            );
          }),
        ),
      ),
    );
  }
}