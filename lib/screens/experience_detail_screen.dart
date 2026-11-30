import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({super.key, required this.experience});

  final Experience experience;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final hasThumbnail = experience.thumbnail.trim().isNotEmpty;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(experience.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasThumbnail) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    experience.thumbnail,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        const Center(child: Icon(Icons.broken_image, size: 48)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              experience.title,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text('Category', style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(experience.category),
            const SizedBox(height: 16),
            Text('Description', style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(experience.description),
            const SizedBox(height: 16),
            Text('Started At', style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(_formatDate(experience.startedAt.toLocal())),
            const SizedBox(height: 16),
            Text('Ended At', style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              experience.endedAt == null
                  ? 'Sedang berjalan'
                  : _formatDate(experience.endedAt!.toLocal()),
            ),
          ],
        ),
      ),
    );
  }
}
