import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../market/models.dart' show LotPhoto;
import '../market/lot_widgets.dart';

/// Horizontal list of picked photos with camera and gallery buttons.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({
    super.key,
    required this.photos,
    required this.onChanged,
    this.max = 4,
    this.addLabel = '',
  });
  final List<Uint8List> photos;
  final ValueChanged<List<Uint8List>> onChanged;
  final int max;
  final String addLabel;

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return;
    onChanged([...photos, await file.readAsBytes()]);
  }

  @override
  Widget build(BuildContext context) {
    Widget add(IconData icon, String label, ImageSource src) => SizedBox(
      width: 96,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => _pick(src),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon),
            if (label.isNotEmpty)
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
          ],
        ),
      ),
    );
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < photos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                children: [
                  LotPhotoView(photo: LotPhoto(bytes: photos[i]), size: 96),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton.filledTonal(
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onChanged([...photos]..removeAt(i)),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
          if (photos.length < max) ...[
            add(Icons.photo_camera_outlined, addLabel, ImageSource.camera),
            const SizedBox(width: 8),
            add(Icons.photo_library_outlined, '', ImageSource.gallery),
          ],
        ],
      ),
    );
  }
}
