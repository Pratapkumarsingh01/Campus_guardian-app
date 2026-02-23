import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/incident_model.dart';

class MediaPreviewWidget extends StatelessWidget {
  final List<MediaFileModel> media;
  final Function(MediaFileModel)? onTap;

  const MediaPreviewWidget({
    super.key,
    required this.media,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        itemBuilder: (context, index) {
          final item = media[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onTap?.call(item),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildMediaWidget(item),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMediaWidget(MediaFileModel item) {
    if (item.type == 'image') {
      return CachedNetworkImage(
        imageUrl: item.url,
        fit: BoxFit.cover,
        placeholder: (context, url) => const Center(
          child: CircularProgressIndicator(),
        ),
        errorWidget: (context, url, error) => const Icon(Icons.error),
      );
    } else if (item.type == 'video') {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (item.thumbnail != null)
            CachedNetworkImage(
              imageUrl: item.thumbnail!,
              fit: BoxFit.cover,
            )
          else
            Container(color: Colors.black),
          const Center(
            child: Icon(
              Icons.play_circle_filled,
              color: Colors.white,
              size: 48,
            ),
          ),
        ],
      );
    } else {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.attach_file, size: 48),
        ),
      );
    }
  }
}

