import 'package:flutter/services.dart';

Future<bool> open(Uri url) async =>
    await const MethodChannel('watchvault/trailer')
        .invokeMethod<bool>('open', url.toString()) ??
    false;
