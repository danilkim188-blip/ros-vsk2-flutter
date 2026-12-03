import 'package:flutter/services.dart';

const _links = MethodChannel('ros_vsk2/links');

Future<bool> openExternalLink(Uri uri) async =>
    await _links.invokeMethod<bool>('open', uri.toString()) ?? false;
