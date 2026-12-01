import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';
import 'package:vytor_ai/features/progress/data/photo_repository.dart';

/// Progress photos on the Progress tab. Needs the `progress_photos`
/// consent; photos never leave the phone.
class PhotosSection extends ConsumerWidget {
  const PhotosSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consented =
        ref.watch(activeConsentsProvider).value?.contains('progress_photos') ??
        false;
    final photos = ref.watch(progressPhotosProvider).value ?? const [];
    final s = context.spacing;
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VSectionHeader(
          'Photos',
          trailing: consented
              ? TextButton.icon(
                  onPressed: () => unawaited(showAddPhotoSheet(context)),
                  icon: const Icon(LucideIcons.camera, size: 18),
                  label: const Text('Add'),
                )
              : null,
        ),
        VCard(
          child: !consented
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Photos show changes the scale misses. They stay '
                      'private on this phone and are never uploaded.',
                      style: context.type.body.copyWith(color: c.muted),
                    ),
                    SizedBox(height: s.md),
                    VButton.secondary(
                      label: 'Turn on progress photos',
                      icon: LucideIcons.lock,
                      onPressed: () => unawaited(
                        ref
                            .read(profileRepositoryProvider)
                            .setConsent('progress_photos', granted: true),
                      ),
                    ),
                  ],
                )
              : photos.isEmpty
              ? Text(
                  'Take a front, side and back photo in the same light every '
                  '2 to 4 weeks.',
                  style: context.type.body.copyWith(color: c.muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.length,
                        separatorBuilder: (_, _) => SizedBox(width: s.sm),
                        itemBuilder: (_, i) => _Thumb(photo: photos[i]),
                      ),
                    ),
                    if (_comparePair(photos) != null) ...[
                      SizedBox(height: s.md),
                      VButton.secondary(
                        label: 'Compare first and latest',
                        icon: LucideIcons.columns2,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                _CompareScreen(pair: _comparePair(photos)!),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// The oldest and newest photo of the most-photographed pose, if that pose
/// has photos on two different days.
(ProgressPhoto, ProgressPhoto)? _comparePair(List<ProgressPhoto> photos) {
  for (final pose in PhotoPose.values) {
    final same = photos.where((p) => p.pose == pose).toList();
    if (same.length >= 2 && same.first.date != same.last.date) {
      return (same.last, same.first);
    }
  }
  return null;
}

class _Thumb extends ConsumerWidget {
  const _Thumb({required this.photo});

  final ProgressPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label =
        '${photo.pose.label}, ${DateFormat('d MMM').format(photo.date)}';
    return Semantics(
      button: true,
      label: '$label photo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _PhotoScreen(photo: photo)),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.chip),
              child: SizedBox(
                width: 84,
                height: 108,
                child: _image(photo.file, context),
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: context.type.caption.copyWith(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

Widget _image(File file, BuildContext context) => Image.file(
  file,
  fit: BoxFit.cover,
  cacheWidth: 400,
  errorBuilder: (_, _, _) => ColoredBox(
    color: context.colors.track,
    child: Icon(LucideIcons.imageOff, color: context.colors.muted),
  ),
);

class _PhotoScreen extends ConsumerWidget {
  const _PhotoScreen({required this.photo});

  final ProgressPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(
        '${photo.pose.label} · ${DateFormat('d MMM yyyy').format(photo.date)}',
      ),
      actions: [
        IconButton(
          tooltip: 'Delete photo',
          icon: const Icon(LucideIcons.trash2),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Delete this photo?'),
                content: const Text('It is removed from this phone for good.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (ok ?? false) {
              await ref.read(photoRepositoryProvider).delete(photo.id);
              if (context.mounted) Navigator.of(context).pop();
            }
          },
        ),
      ],
    ),
    body: Center(
      child: InteractiveViewer(
        child: Image.file(
          photo.file,
          errorBuilder: (_, _, _) => const Text('Photo not found'),
        ),
      ),
    ),
  );
}

class _CompareScreen extends StatelessWidget {
  const _CompareScreen({required this.pair});

  final (ProgressPhoto, ProgressPhoto) pair;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');
    final s = context.spacing;
    Widget side(ProgressPhoto p) => Expanded(
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: SizedBox.expand(child: _image(p.file, context)),
            ),
          ),
          SizedBox(height: s.xs),
          Text(fmt.format(p.date), style: context.type.bodyStrong),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text('${pair.$1.pose.label}: then and now')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(s.md),
          child: Row(
            children: [
              side(pair.$1),
              SizedBox(width: s.sm),
              side(pair.$2),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pose choice + camera or gallery. The image is resized (max 1600 px,
/// JPEG 85 %) before it's stored.
Future<void> showAddPhotoSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  builder: (_) => const _AddPhotoSheet(),
);

class _AddPhotoSheet extends ConsumerStatefulWidget {
  const _AddPhotoSheet();

  @override
  ConsumerState<_AddPhotoSheet> createState() => _AddPhotoSheetState();
}

class _AddPhotoSheetState extends ConsumerState<_AddPhotoSheet> {
  PhotoPose _pose = PhotoPose.front;
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _busy = true);
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (x != null) {
        await ref.read(photoRepositoryProvider).add(File(x.path), _pose);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't add the photo. Try again.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add a progress photo', style: context.type.h2),
            SizedBox(height: s.xs),
            Text(
              'Saved privately on this phone, not in your gallery.',
              style: context.type.caption,
            ),
            SizedBox(height: s.md),
            VSegmented<PhotoPose>(
              segments: [
                for (final p in PhotoPose.values)
                  VSegment(value: p, label: p.label),
              ],
              selected: _pose,
              onChanged: (p) => setState(() => _pose = p),
            ),
            SizedBox(height: s.md),
            VButton(
              label: 'Take photo',
              icon: LucideIcons.camera,
              loading: _busy,
              onPressed: _busy
                  ? null
                  : () => unawaited(_pick(ImageSource.camera)),
            ),
            SizedBox(height: s.sm),
            VButton.secondary(
              label: 'Choose from gallery',
              icon: LucideIcons.image,
              onPressed: _busy
                  ? null
                  : () => unawaited(_pick(ImageSource.gallery)),
            ),
          ],
        ),
      ),
    );
  }
}
