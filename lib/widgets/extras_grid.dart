import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/strings.dart';
import 'vital_tile.dart';

class ExtrasGrid extends StatelessWidget {
  final List<String> extras;

  const ExtrasGrid({super.key, required this.extras});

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
          children: List.generate(5, (i) {
            return VitalTile(
              label: AppStrings.extraLabels[i],
              value: extras[i],
              unit: '',
              color: AppColors.extraTileColor,
            );
          }),
        ),
      ),
    );
  }
}