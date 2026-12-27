import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';

@JS('agrogradeCheckCameraTorch')
external JSString? _jsCheckCameraTorch();

@JS('agrogradeSetCameraTorch')
external JSPromise<JSString>? _jsSetCameraTorch(JSBoolean enabled);

@JS('eval')
external JSAny? _eval(JSString code);

class WebCameraFlash {
  static bool _hasFn(String name) {
    try {
      final res = _eval('typeof window.$name === "function"'.toJS);
      return res != null && res.dartify() == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isSupported() async {
    try {
      if (!_hasFn('agrogradeCheckCameraTorch')) return false;
      final jsRes = _jsCheckCameraTorch();
      if (jsRes == null) return false;
      final decoded = jsonDecode(jsRes.toDart) as Map<String, dynamic>;
      return decoded['supported'] == true;
    } catch (e) {
      debugPrint('[WebCameraFlash] isSupported error: $e');
      return false;
    }
  }

  static Future<bool> setTorch(bool enabled) async {
    try {
      if (!_hasFn('agrogradeSetCameraTorch')) return false;
      final jsPromise = _jsSetCameraTorch(enabled.toJS);
      if (jsPromise == null) return false;
      final jsRes = await jsPromise.toDart;
      final decoded = jsonDecode(jsRes.toDart) as Map<String, dynamic>;
      return decoded['applied'] == true;
    } catch (e) {
      debugPrint('[WebCameraFlash] setTorch($enabled) error: $e');
      return false;
    }
  }
}

