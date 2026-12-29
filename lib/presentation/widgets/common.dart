import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models.dart';
import '../l10n.dart';
import '../theme.dart';

const double pagePadding = 18;

// 日期 / 问候 / 学习状态的本地化入口（旧的 weekdayZh / greetingZh / statusZh
// 已改为带语言参数的版本，调用方从 AppSettings 取当前生效语言）。
String weekdayNameFor(AppLanguage lang, DateTime d) =>
    weekdayName(lang, d.weekday);

String greetingForDate(AppLanguage lang, DateTime now) =>
    greetingFor(lang, now.hour);

String statusLabelFor(AppLanguage lang, LearnStatus s) =>
    statusLabel(lang, s);

Color statusColor(BuildContext context, LearnStatus s) => switch (s) {
      LearnStatus.fresh => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
      LearnStatus.learning => Colors.amber.shade700,
      LearnStatus.review => Colors.orange.shade700,
      LearnStatus.mastered => AppColors.accent,
    };

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context).textTheme.titleLarge),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.55))),
      ),
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

class CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.accent.withValues(alpha: 0.25),
      labelStyle: TextStyle(
        color: selected
            ? AppColors.accent
            : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
          color: selected
              ? AppColors.accent
              : Theme.of(context).dividerColor),
      backgroundColor: Theme.of(context).cardTheme.color,
      showCheckmark: false,
    );
  }
}

/// 单词详情正文（详情页与学习页共用）。
/// 分区标题（中文释义 / 英文释义 / 例句 …）是界面文案，走本地化；
/// 单词本身的中英文释义、例句、记忆提示是学习内容，保持原样。
class WordDetailBody extends StatelessWidget {
  final WordEntry word;
  final bool showMeaning; // 学习模式：释义分阶段显示
  final VoidCallback? onSpeak;
  final bool ttsAvailable;
  const WordDetailBody({
    super.key,
    required this.word,
    this.showMeaning = true,
    this.onSpeak,
    this.ttsAvailable = true,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final secondary = Theme.of(context)
        .colorScheme
        .onSurface
        .withValues(alpha: 0.6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(word.word,
                  style: Theme.of(context).textTheme.displayLarge),
            ),
            if (onSpeak != null)
              IconButton(
                tooltip: settings.tr('detail.ttsTooltip'),
                onPressed: ttsAvailable ? onSpeak : null,
                icon: const Icon(Icons.volume_up_outlined),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          settings.tr('detail.phoneticLine', {
            'uk': word.phoneticUk,
            'us': word.phoneticUs,
          }),
          style: TextStyle(color: secondary),
        ),
        const SizedBox(height: 4),
        Text(word.partOfSpeech,
            style: const TextStyle(
                color: AppColors.accent, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        if (showMeaning) ...[
          Text(settings.tr('detail.meaningZh'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(word.meaningZh,
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 14),
          Text(settings.tr('detail.meaningEn'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(word.meaningEn,
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 14),
          Text(settings.tr('detail.examples'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          for (var i = 0; i < word.examples.length; i++) ...[
            Text('${i + 1}. ${word.examples[i].en}',
                style: Theme.of(context).textTheme.bodyLarge),
            Text(word.examples[i].zh,
                style: TextStyle(color: secondary)),
            const SizedBox(height: 10),
          ],
          if (word.synonyms.isNotEmpty) ...[
            Text(settings.tr('detail.synonyms'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(word.synonyms.join(' · ')),
            const SizedBox(height: 14),
          ],
          if (word.antonyms.isNotEmpty) ...[
            Text(settings.tr('detail.antonyms'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(word.antonyms.join(' · ')),
            const SizedBox(height: 14),
          ],
          Text(settings.tr('detail.memoryTip'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(word.memoryTip,
              style: Theme.of(context).textTheme.bodyLarge),
        ] else ...[
          Text(settings.tr('words.thinkFirst'),
              style: TextStyle(color: secondary)),
        ],
        const SizedBox(height: 8),
        Text(
          settings.tr('detail.ttsNote'),
          style: TextStyle(fontSize: 12, color: secondary),
        ),
      ],
    );
  }
}
