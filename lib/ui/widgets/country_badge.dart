/// Ülke kodu rozeti — emoji bayraklar yerine her platformda aynı görünen etiket.
library;

import 'package:flutter/material.dart';

import '../theme.dart';

class CountryBadge extends StatelessWidget {
  const CountryBadge(this.code, {super.key, this.compact = true});

  final String code;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (code.isEmpty) return const SizedBox.shrink();
    final tv = TvTheme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          fontFamily: Tv.bodyFont,
          fontSize: compact ? 8.5 : 10,
          fontWeight: FontWeight.w700,
          letterSpacing: compact ? 0.5 : 0.7,
          color: tv.accent.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}
