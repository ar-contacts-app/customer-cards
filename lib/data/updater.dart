import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

const releasesApi =
    'https://api.github.com/repos/ar-contacts-app/customer-cards/releases/latest';

const _channel = MethodChannel('com.ahib.customer_cards/install');

/// Compares dotted versions such as `1.0.2` and `v1.2.0`.
/// Returns -1 when [a] is older, 0 when equal, 1 when newer.
int compareVersions(String a, String b) {
  List<int> parts(String v) {
    final clean = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    return clean
        .split('.')
        .map((s) => int.tryParse(RegExp(r'^\d+').stringMatch(s) ?? '') ?? 0)
        .toList();
  }

  final x = parts(a);
  final y = parts(b);
  final n = x.length > y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final l = i < x.length ? x[i] : 0;
    final r = i < y.length ? y[i] : 0;
    if (l != r) return l < r ? -1 : 1;
  }
  return 0;
}

/// The installed version, read from the APK itself so it can never drift
/// from what was actually built.
Future<String> currentVersion() async {
  try {
    return await _channel.invokeMethod<String>('version') ?? '0.0.0';
  } catch (_) {
    return '0.0.0';
  }
}

class Release {
  final String version;
  final String? apkUrl;
  const Release(this.version, this.apkUrl);
}

Release? parseRelease(String json) {
  try {
    final map = jsonDecode(json) as Map<String, dynamic>;
    final tag = (map['tag_name'] as String?)?.trim();
    if (tag == null || tag.isEmpty) return null;
    String? url;
    final assets = map['assets'];
    if (assets is List) {
      for (final a in assets) {
        if (a is Map &&
            (a['name'] as String?)?.toLowerCase().endsWith('.apk') == true) {
          url = a['browser_download_url'] as String?;
          if (url != null && url.isNotEmpty) break;
          url = null;
        }
      }
    }
    return Release(tag.replaceFirst(RegExp(r'^[vV]'), ''), url);
  } catch (_) {
    return null;
  }
}

Future<Release?> fetchLatestRelease(
    {Duration timeout = const Duration(seconds: 15)}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.getUrl(Uri.parse(releasesApi));
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    req.headers.set(HttpHeaders.userAgentHeader, 'customer-cards');
    final res = await req.close().timeout(timeout);
    if (res.statusCode != 200) {
      await res.drain<void>();
      return null;
    }
    return parseRelease(await res.transform(utf8.decoder).join());
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Downloads the APK into the app cache folder.
Future<File> downloadApk(String url, String version,
    {Duration timeout = const Duration(minutes: 5)}) async {
  final dir = await _channel.invokeMethod<String>('cacheDir');
  final file = File('$dir/customer-cards-$version.apk');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await client.getUrl(Uri.parse(url));
    req.headers.set(HttpHeaders.userAgentHeader, 'customer-cards');
    final res = await req.close().timeout(timeout);
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final sink = file.openWrite();
    await res.pipe(sink);
    return file;
  } finally {
    client.close(force: true);
  }
}

/// Hands the APK to Android's installer: `installed`, `needPermission`, `error`.
Future<String> installApk(String path) async {
  try {
    return await _channel.invokeMethod<String>('installApk', {'path': path}) ??
        'error';
  } catch (_) {
    return 'error';
  }
}
