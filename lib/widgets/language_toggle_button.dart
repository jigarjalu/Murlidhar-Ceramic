import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../features/common/providers/language_provider.dart';

class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final isGu = lang == 'gu';

    return Tooltip(
      message: isGu ? 'Switch to English' : 'ગુજરાતીમાં બદલો',
      child: InkWell(
        onTap: () => ref.read(languageProvider.notifier).toggleLanguage(),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.goldStart.withAlpha(45),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.goldStart.withAlpha(150),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.translate_rounded,
                size: 13,
                color: AppColors.goldAccent,
              ),
              const SizedBox(width: 4),
              Text(
                isGu ? 'ગુ' : 'EN',
                style: AppTypography.dynamicBody(
                  isGu ? 'ગુ' : 'EN',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
