import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Finds a newer release on GitHub and downloads it. Android only installs it when it is signed with
/// the same key as the installed app.
class UpdateService extends ChangeNotifier with WidgetsBindingObserver
{
  static const String _latest = "https://api.github.com/repos/marcusbandit/bandit-tv-launcher/releases/latest";
  static const String _asset = "bandit-tv-launcher.apk";
  static const Duration _checkInterval = Duration(hours: 4);
  static const Duration _stalled = Duration(minutes: 1);
  static const Duration _offerInterval = Duration(hours: 24);

  final FLauncherChannel _channel;
  final SettingsService _settings;

  DateTime? _checkedAt;
  File? _ready;

  UpdateService(this._channel, this._settings) {
    WidgetsBinding.instance.addObserver(this);
    Timer.periodic(const Duration(minutes: 30), (_) => _check());
    _check();
  }

  bool get isReady => _ready != null;

  /// Whether it is time to show the update on the home screen, which happens once a day at most.
  bool get shouldOffer =>
      isReady && DateTime.now().difference(_settings.updateOfferedAt).abs() > _offerInterval;

  Future<void> install() async {
    File? update = _ready;
    if (update != null && await update.exists()) {
      await _channel.installUpdate(update.path);
      return;
    }

    // Android cleared the cache, so download it again
    _ready = null;
    _checkedAt = null;
    notifyListeners();
    await _check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check();
      notifyListeners();
    }
  }

  Future<void> _check() async {
    DateTime now = DateTime.now();
    if (_checkedAt != null && now.difference(_checkedAt!).abs() < _checkInterval) {
      return;
    }
    _checkedAt = now;

    HttpClient? client;
    try {
      client = await _client();
      Map<String, dynamic> release = jsonDecode(await utf8.decodeStream((await _get(client, _latest)).timeout(_stalled)));
      String version = (release["tag_name"] as String).replaceFirst("v", "");
      Directory directory = Directory("${(await getTemporaryDirectory()).path}/updates");
      File file = File("${directory.path}/$version.apk");

      if (!isNewer(version, (await PackageInfo.fromPlatform()).version)) {
        await _discard(directory);
        return;
      }

      Map<String, dynamic> asset = (release["assets"] as List).firstWhere((asset) => asset["name"] == _asset);
      if (!await _matches(file, asset["digest"])) {
        await _discard(directory);
        await directory.create(recursive: true);
        await (await _get(client, asset["browser_download_url"])).timeout(_stalled).pipe(file.openWrite());

        if (!await _matches(file, asset["digest"])) {
          throw const HttpException("The download is damaged");
        }
      }

      _ready = file;
      notifyListeners();
    }
    catch (error) {
      // Offline, or GitHub is: try again at the next half hour
      debugPrint("Update check failed: $error");
      _checkedAt = null;
    }
    finally {
      client?.close();
    }
  }

  Future<void> _discard(Directory directory) async {
    if (_ready != null) {
      _ready = null;
      notifyListeners();
    }
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  /// An old TV misses the root certificates that GitHub uses now, so the app brings its own.
  Future<HttpClient> _client() async {
    ByteData certificates = await rootBundle.load("assets/cacert.pem");
    SecurityContext context = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(certificates.buffer.asUint8List());

    return HttpClient(context: context)
      ..connectionTimeout = const Duration(seconds: 20)
      ..userAgent = "bandit-tv-launcher";
  }

  Future<HttpClientResponse> _get(HttpClient client, String url) async {
    HttpClientResponse response = await (await client.getUrl(Uri.parse(url))).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException("${response.statusCode}", uri: Uri.parse(url));
    }

    return response;
  }

  Future<bool> _matches(File file, String digest) async =>
      await file.exists() && "sha256:${await sha256.bind(file.openRead()).first}" == digest;

  @visibleForTesting
  static bool isNewer(String version, String installed) {
    List<int> a = version.split(".").map(int.parse).toList();
    List<int> b = installed.split(".").map(int.parse).toList();

    for (int i = 0; i < 3; ++i) {
      if (a[i] != b[i]) {
        return a[i] > b[i];
      }
    }

    return false;
  }
}
