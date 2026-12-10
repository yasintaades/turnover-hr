import 'package:flutter/material.dart';
import '../models/hr_models.dart';
import '../theme/app_theme.dart';

/// Badge status risiko turnover dengan warna semantik & ikon yang konsisten.
class RiskBadge extends StatelessWidget {
  const RiskBadge({
    super.key,
    required this.riskLevel,
    this.probability,
    this.compact = false,
  });

  final RiskLevel riskLevel;
  final double? probability;
  final bool compact;

  IconData get _icon {
    switch (riskLevel) {
      case RiskLevel.low:
        return Icons.verified_user_rounded;
      case RiskLevel.medium:
        return Icons.warning_amber_rounded;
      case RiskLevel.high:
        return Icons.trending_up_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final fg = AppColors.riskColor(riskLevel);
    final bg = AppColors.riskBgColor(riskLevel, brightness);
    final probText = probability != null
        ? ' • ${(probability! * 100).round()}%'
        : '';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 5),
          Text(
            '${riskLevel.label}$probText',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 11 : 12,
                ),
          ),
        ],
      ),
    );
  }
}
