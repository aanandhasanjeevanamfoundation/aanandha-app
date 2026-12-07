import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/article_image.dart';
import '../widgets/ui.dart';
import 'article_detail_screen.dart';

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({super.key});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final shown = _category == 'All'
        ? articles
        : articles.where((a) => a.category == _category).toList();
    return Scaffold(
      appBar: plainAppBar('Articles'),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              itemCount: articleCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = articleCategories[i];
                return ChoiceChip(
                  label: Text(c),
                  selected: c == _category,
                  selectedColor: AppColors.green,
                  labelStyle: TextStyle(
                    color: c == _category ? Colors.white : AppColors.text,
                  ),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _category = c),
                );
              },
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('No articles in this category'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _ArticleTile(article: shown[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ArticleTile extends StatelessWidget {
  const _ArticleTile({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ArticleDetailScreen(article: article),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: ArticleImage(article: article, height: 92),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  '${article.date}   •   ${article.readMin} min read',
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
