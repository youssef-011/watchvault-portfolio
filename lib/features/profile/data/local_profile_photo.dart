import 'package:flutter/services.dart';

class LocalProfilePhoto {
  const LocalProfilePhoto();

  static const channel = MethodChannel('watchvault/profile_photo');

  Future<Uint8List?> read(String uid) =>
      channel.invokeMethod<Uint8List>('read', {'uid': uid});

  Future<Uint8List?> pick() => channel.invokeMethod<Uint8List>('pick');

  Future<void> save(String uid, Uint8List bytes) =>
      channel.invokeMethod<void>('save', {'uid': uid, 'bytes': bytes});

  Future<void> remove(String uid) =>
      channel.invokeMethod<void>('remove', {'uid': uid});
}
