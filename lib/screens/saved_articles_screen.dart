import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../services/saved_articles.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/article_image.dart';
import '../widgets/ui.dart';
import 'article_detail_screen.dart';

class SavedArticlesScreen extends StatelessWidget {
  const SavedArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Saved Articles'),
      body: ListenableBuilder(
        listenable: savedArticles,
        builder: (context, _) {
          final saved = articles
              .where((a) => savedArticles.isSaved(a.title))
              .toList();
          if (saved.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_border,
                      size: 56,
                      color: AppColors.muted,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No saved articles yet.\nTap the bookmark on an article to keep it here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: saved.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final a = saved[i];
              return SoftCard(
                padding: const EdgeInsets.all(10),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ArticleDetailScreen(article: a),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: ArticleImage(
                        article: a,
                        height: 84,
                        showSun: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${a.date}  •  ${a.readMin} min read',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Remove'),
                      icon: const Icon(Icons.bookmark, color: AppColors.green),
                      onPressed: () => savedArticles.toggle(a.title),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
