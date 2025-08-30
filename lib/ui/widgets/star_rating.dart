import 'package:flutter/material.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final Color? color;
  final bool isEditable;
  final Function(double)? onRatingChanged;

  const StarRating({
    super.key,
    required this.rating,
    this.size = 24.0,
    this.color,
    this.isEditable = false,
    this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return GestureDetector(
          onTap: isEditable
              ? () => onRatingChanged?.call(index + 1.0)
              : null,
          child: Icon(
            index < rating.floor()
                ? Icons.star
                : (index < rating.ceil() && index >= rating.floor())
                    ? Icons.star_half
                    : Icons.star_border,
            color: color ?? AppColor.themeColor,
            size: size,
          ),
        );
      }),
    );
  }
} 