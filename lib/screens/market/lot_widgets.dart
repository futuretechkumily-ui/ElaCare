import 'package:material_ui/material_ui.dart';

import '../common/photo_viewer.dart';

import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/app_theme.dart';

/// Shows a lot photo from memory or network, or a placeholder.
class LotPhotoView extends StatelessWidget {
  const LotPhotoView({super.key, this.photo, this.size = 88});
  final LotPhoto? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (photo?.bytes != null) {
      child = Image.memory(photo!.bytes!, fit: BoxFit.cover);
    } else if (photo?.url != null) {
      child = Image.network(
        photo!.url!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    } else {
      child = Icon(Icons.spa_outlined, color: context.ink(Color(0xFF1E5B3A)));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: context.tint(Color(0xFFDCE7DA)),
        child: child,
      ),
    );
  }
}

ImageProvider? lotImage(LotPhoto p) => p.bytes != null
    ? MemoryImage(p.bytes!)
    : p.url != null
    ? NetworkImage(p.url!)
    : null;

/// Opens all photos of [lot] full screen: pinch or double-tap to zoom.
Future<void> openLotPhotos(BuildContext context, Lot lot, {int index = 0}) =>
    PhotoViewerScreen.openImages(
      context,
      [for (final p in lot.photos) ?lotImage(p)],
      index: index,
      title: lot.code,
    );

/// Bigger strip of all lot photos; tap one to zoom.
class LotPhotoStrip extends StatelessWidget {
  const LotPhotoStrip({super.key, required this.lot});
  final Lot lot;

  @override
  Widget build(BuildContext context) {
    if (lot.photos.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: lot.photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => GestureDetector(
          key: Key('strip-photo-$i'),
          onTap: () => openLotPhotos(context, lot, index: i),
          child: LotPhotoView(photo: lot.photos[i], size: 132),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: context.ink(color),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Color lotStatusColor(LotStatus s) => switch (s) {
  LotStatus.open => const Color(0xFF1E5B3A),
  LotStatus.sold => const Color(0xFF8A5A12),
  LotStatus.withdrawn => const Color(0xFF56615A),
};

Color quoteStatusColor(QuoteStatus s) => switch (s) {
  QuoteStatus.pending => const Color(0xFF24507F),
  QuoteStatus.accepted => const Color(0xFF1E5B3A),
  QuoteStatus.countered => const Color(0xFF8A5A12),
  QuoteStatus.rejected || QuoteStatus.expired => const Color(0xFF9B2C2C),
};

String formatKg(double kg) =>
    kg == kg.roundToDouble() ? '${kg.round()} kg' : '$kg kg';

String formatDate(DateTime d) {
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${m[d.month - 1]}';
}

String formatDateTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final mm = d.minute.toString().padLeft(2, '0');
  return '${formatDate(d)}, $h:$mm ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// One-line quality summary, e.g. "8 mm bold · 415 g/L · 10% · Dark green".
String lotQuality(Lot lot, AppState app) => [
  if (lot.isPepper) app.t('crop.pepper'),
  lot.sizeGrade,
  if (lot.literWeight != null) '${lot.literWeight} g/L',
  if (lot.moisturePct != null)
    '${lot.moisturePct!.toStringAsFixed(lot.moisturePct! % 1 == 0 ? 0 : 1)}%',
  if (!lot.isPepper) app.t('colour.${lot.colour}'),
].join(' · ');

/// Card showing a lot's photo, size and quality.
class LotCard extends StatelessWidget {
  const LotCard({
    super.key,
    required this.lot,
    this.showOwner = false,
    this.footer,
    this.onTap,
  });
  final Lot lot;
  final bool showOwner;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    key: Key('lot-photo-${lot.id}'),
                    onTap: lot.photos.isEmpty
                        ? null
                        : () => openLotPhotos(context, lot),
                    child: Stack(
                      children: [
                        LotPhotoView(
                          photo: lot.photos.isEmpty ? null : lot.photos.first,
                        ),
                        if (lot.photos.isNotEmpty)
                          Positioned(
                            right: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.zoom_in,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  if (lot.photos.length > 1)
                                    Text(
                                      ' ${lot.photos.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${lot.code} · ${formatKg(lot.quantityKg)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Flexible(
                              child: StatusChip(
                                label: app.t('lot.status.${lot.status.name}'),
                                color: lotStatusColor(lot.status),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lotQuality(lot, app),
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          showOwner
                              ? '${lot.planterName} · ${lot.place}'
                              : lot.place,
                          style: theme.textTheme.bodySmall,
                        ),
                        if (lot.askingPrice != null)
                          Text(
                            '${app.t('buyer.asking')}: ${formatInr(lot.askingPrice!)}${app.t('perKg')}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.ink(Color(0xFF8A5A12)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
