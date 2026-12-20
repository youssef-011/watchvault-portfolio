import 'package:flutter/services.dart';

import 'trailer_link_native.dart'
    if (dart.library.js_interop) 'trailer_link_web.dart'
    as platform;

Future<bool> openTrailer(Uri url) async {
  if (url.scheme != 'https' ||
      url.userInfo.isNotEmpty ||
      !const {'www.youtube.com', 'vimeo.com'}.contains(url.host)) {
    return false;
  }
  try {
    return await platform.open(url);
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
