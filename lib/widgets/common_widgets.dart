import "package:flutter/material.dart";

class LoadingView extends StatelessWidget {
  final String message;
  const LoadingView({super.key, this.message = "Loading..."});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: Color(0xFF6F7C7C))),
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyView({super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: const Color(0xFF8FB7B0)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(color: Color(0xFF6F7C7C)), textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class AppNetworkImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  const AppNetworkImage({super.key, required this.url, this.width, this.height, this.fit = BoxFit.cover, this.borderRadius});

  Widget _placeholder(IconData icon) => Container(
        width: width,
        height: height,
        color: const Color(0xFFF2F4F4),
        alignment: Alignment.center,
        child: Icon(icon, color: const Color(0xFF9AA7A7), size: 32),
      );

  Widget _loading() => Container(
        width: width,
        height: height,
        color: const Color(0xFFF7F8F8),
        alignment: Alignment.center,
        child: const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
      );

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (url.isEmpty) {
      image = _placeholder(Icons.image_outlined);
    } else if (url.startsWith('assets/')) {
      image = Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _placeholder(Icons.broken_image_outlined),
      );
    } else {
      image = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _placeholder(Icons.broken_image_outlined),
        loadingBuilder: (context, child, progress) => progress == null ? child : _loading(),
      );
    }
    if (borderRadius != null) return ClipRRect(borderRadius: borderRadius!, child: image);
    return image;
  }
}
