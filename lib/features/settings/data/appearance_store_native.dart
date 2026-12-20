import 'package:flutter/services.dart';

const _channel = MethodChannel('watchvault/appearance');

Future<String?> readAppearance() => _channel.invokeMethod<String>('read');
Future<void> writeAppearance(String value) =>
    _channel.invokeMethod<void>('write', value);
