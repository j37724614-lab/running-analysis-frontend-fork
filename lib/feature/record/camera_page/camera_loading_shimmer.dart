import 'package:flutter/material.dart';
import 'package:frontend/widget/loading_icon.dart';
import 'package:shimmer/shimmer.dart';

/// Shown where the preview comes, while the camera opens.
class CameraLoadingShimmer extends StatelessWidget {
  const CameraLoadingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9, // 使用普遍的橫向比例，與初始化後的預期比例一致
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Shimmer.fromColors(
              baseColor: Theme.of(context).primaryColorDark.withValues(alpha: 0.3),
              highlightColor: Colors.white,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            LoadingIcon(),
          ],
        ),
      ),
    );
  }
}
