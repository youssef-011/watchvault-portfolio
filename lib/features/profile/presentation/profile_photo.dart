import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../auth/application/auth_scope.dart';
import '../data/local_profile_photo.dart';

class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.uid,
    required this.enabled,
    required this.fallback,
    this.store = const LocalProfilePhoto(),
  });

  final String? uid;
  final bool enabled;
  final Widget fallback;
  final LocalProfilePhoto store;

  @override
  Widget build(BuildContext context) {
    final account = uid;
    if (!enabled || account == null) return fallback;
    return _AccountPhoto(
      key: ValueKey(account),
      uid: account,
      store: store,
      fallback: fallback,
    );
  }
}

class _AccountPhoto extends StatefulWidget {
  const _AccountPhoto({
    super.key,
    required this.uid,
    required this.store,
    required this.fallback,
  });

  final String uid;
  final LocalProfilePhoto store;
  final Widget fallback;

  @override
  State<_AccountPhoto> createState() => _AccountPhotoState();
}

class _AccountPhotoState extends State<_AccountPhoto> {
  late Future<Uint8List?> _photo = widget.store.read(widget.uid);
  bool _busy = false;

  bool get _active {
    if (!mounted) return false;
    final auth = AuthScope.maybeOf(context);
    return auth?.account?.uid == widget.uid &&
        auth?.sessionFailed == false &&
        auth?.restoring == false;
  }

  Future<void> _edit(bool hasPhoto) async {
    if (_busy || !_active) return;
    setState(() => _busy = true);
    try {
      final action = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('Profile photo'),
                subtitle: Text('Stored on this device only.'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(hasPhoto ? 'Replace photo' : 'Choose photo'),
                onTap: () => Navigator.pop(context, 'pick'),
              ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Remove photo'),
                  onTap: () => Navigator.pop(context, 'remove'),
                ),
            ],
          ),
        ),
      );
      if (!_active || action == null) return;
      if (action == 'remove') {
        await widget.store.remove(widget.uid);
      } else {
        final selected = await widget.store.pick();
        if (!_active || selected == null) return;
        final codec = await ui.instantiateImageCodec(selected);
        try {
          final frame = await codec.getNextFrame();
          try {
            if (!mounted || !_active) return;
            final route = DialogRoute<Uint8List>(
              context: context,
              builder: (_) => _PhotoCrop(uid: widget.uid, image: frame.image),
            );
            final cropped = await Navigator.of(
              context,
              rootNavigator: true,
            ).push(route);
            await route.completed;
            if (!_active || cropped == null) return;
            await widget.store.save(widget.uid, cropped);
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
      if (_active) {
        setState(() => _photo = widget.store.read(widget.uid));
      }
    } on Object {
      if (mounted && _active) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update your profile photo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (bytes == null || bytes.isEmpty)
            widget.fallback
          else
            ClipOval(
              child: Image.memory(
                bytes,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                semanticLabel: 'Profile photo',
                errorBuilder: (_, _, _) => widget.fallback,
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Edit profile photo',
            onPressed: _busy || snapshot.connectionState != ConnectionState.done
                ? null
                : () => _edit(bytes != null),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      );
    },
  );
}

class _PhotoCrop extends StatefulWidget {
  const _PhotoCrop({required this.uid, required this.image});

  final String uid;
  final ui.Image image;

  @override
  State<_PhotoCrop> createState() => _PhotoCropState();
}

class _PhotoCropState extends State<_PhotoCrop> {
  double _zoom = 1;
  double _horizontal = .5;
  double _vertical = .5;
  bool _saving = false;
  bool _failed = false;

  Rect get _crop {
    final width = widget.image.width.toDouble();
    final height = widget.image.height.toDouble();
    final edge = width < height ? width : height;
    final size = edge / _zoom;
    return Rect.fromLTWH(
      (width - size) * _horizontal,
      (height - size) * _vertical,
      size,
      size,
    );
  }

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    final recorder = ui.PictureRecorder();
    final edge = _crop.width.floor().clamp(1, 384);
    final rect = Rect.fromLTWH(0, 0, edge.toDouble(), edge.toDouble());
    final canvas = Canvas(recorder);
    canvas.drawColor(Colors.black, BlendMode.src);
    canvas.drawImageRect(
      widget.image,
      _crop,
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(edge, edge);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(
            context,
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        }
      } finally {
        image.dispose();
      }
    } on Object {
      if (mounted) {
        setState(() {
          _failed = true;
          _saving = false;
        });
      }
    } finally {
      picture.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    if (auth?.account?.uid != widget.uid || auth?.sessionFailed != false) {
      return AlertDialog(
        title: const Text('Account changed'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
    }
    return AlertDialog(
      title: const Text('Crop profile photo'),
      scrollable: true,
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Semantics(
                image: true,
                label: 'Square profile photo preview',
                child: CustomPaint(painter: _CropPreview(widget.image, _crop)),
              ),
            ),
            _slider('Zoom', _zoom, (value) => _zoom = value, min: 1, max: 3),
            if (_crop.width < widget.image.width)
              _slider(
                'Horizontal position',
                _horizontal,
                (value) => _horizontal = value,
              ),
            if (_crop.height < widget.image.height)
              _slider(
                'Vertical position',
                _vertical,
                (value) => _vertical = value,
              ),
            if (_failed) const Text('Could not prepare the photo. Try again.'),
            const Text('Stored on this device only.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _confirm,
          child: const Text('Save photo'),
        ),
      ],
    );
  }

  Widget _slider(
    String label,
    double value,
    ValueChanged<double> change, {
    double min = 0,
    double max = 1,
  }) => Row(
    children: [
      Expanded(child: Text(label)),
      Expanded(
        child: Semantics(
          label: label,
          child: Slider(
            min: min,
            max: max,
            value: value,
            onChanged: _saving
                ? null
                : (value) => setState(() => change(value)),
          ),
        ),
      ),
    ],
  );
}

class _CropPreview extends CustomPainter {
  const _CropPreview(this.image, this.crop);

  final ui.Image image;
  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    image,
    crop,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.high,
  );

  @override
  bool shouldRepaint(_CropPreview oldDelegate) =>
      image != oldDelegate.image || crop != oldDelegate.crop;
}
