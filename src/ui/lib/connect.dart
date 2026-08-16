import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as path;
import 'package:http/http.dart' as http;

/// Check whether a local TCP port is available for binding.
Future<bool> is_port_available(int port, [String? host]) async {
  host ??= '127.0.0.1';
  try {
    final serverSocket = await ServerSocket.bind(host, port);
    await serverSocket.close();
    return true;
  } on SocketException catch (_) {
    return false;
  }
}

/// Exception thrown when the Python API returns an error response.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Locate the project root (where `server.py` lives).
String? findProjectRoot([String? start]) {
  final candidates = <String>{
    if (start != null) start,
    Directory.current.path,
    File(Platform.resolvedExecutable).parent.path,
  };
  for (final candidate in candidates) {
    var dir = Directory(candidate);
    for (var i = 0; i < 8; i++) {
      final sep = Platform.pathSeparator;
      if (File('${dir.path}${sep}server.py').existsSync() ||
          File('${dir.path}${sep}text_server.py').existsSync()) {
        return dir.path;
      }
      final parent = dir.parent;
      if (parent.path == dir.path) {
        break;
      }
      dir = parent;
    }
  }
  return null;
}

/// Minimal JSON HTTP client for the Python server.
class Connect {
  String URL;
  Map<String, String> headers = {
    "Content-Type": "application/json; charset=utf-8",
  };

  Connect(String url)
    : URL = (url.startsWith("http") ? url : "http://$url").replaceFirst(
        RegExp(r'/+$'),
        '',
      );

  Uri _uri(String path) {
    var p = path;
    if (!p.startsWith("/")) {
      p = "/$p";
    }
    return Uri.parse("$URL$p");
  }

  Map<String, dynamic> _decode(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    final dynamic data = jsonDecode(body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = "HTTP ${response.statusCode}";
      if (data is Map && data["message"] != null) {
        message = data["message"].toString();
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw ApiException("响应格式错误: $body", statusCode: response.statusCode);
  }

  Future<http.Response> post(
    Map<String, dynamic> body, {
    Map<String, String>? headers,
    String? path,
  }) async {
    headers ??= this.headers;
    return http
        .post(_uri(path ?? ""), headers: headers, body: json.encode(body))
        .timeout(const Duration(seconds: 5));
  }

  Future<http.Response> get({
    Map<String, String>? headers,
    String? path,
  }) async {
    final h = headers;
    return http
        .get(_uri(path ?? ""), headers: h)
        .timeout(const Duration(seconds: 5));
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    return _decode(await get(path: path));
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    return _decode(await post(body, path: path, headers: headers));
  }
}

/// Manages the connection to the local Python server.
///
/// It tries to connect to the default 127.0.0.1:5000 first; if that fails it
/// auto-starts `server.py` from the project root on a free port.
class PythonBridge {
  PythonBridge._();

  static final PythonBridge instance = PythonBridge._();

  Connect? _client;
  Process? _process;
  String? lastError;
  bool _starting = false;

  Connect? get client => _client;
  bool get isConnected => _client != null;

  /// Ensure there is a working Python connection.
  ///
  /// If [allowStart] is true and no server is listening on the default port,
  /// this will try to launch the local Python server automatically.
  Future<bool> ensureConnected({bool allowStart = true}) async {
    if (_client != null) {
      try {
        await _client!.getJson('/api/health');
        return true;
      } catch (_) {
        _client = null;
        _process?.kill();
        _process = null;
      }
    }

    if (_starting) {
      for (var i = 0; i < 100; i++) {
        await Future.delayed(const Duration(milliseconds: 200));
        if (_client != null) return true;
        if (!_starting) break;
      }
      return false;
    }

    _starting = true;
    try {
      // Try the conventional fixed port first, useful when the user starts
      // the server manually.
      final defaultClient = Connect('http://127.0.0.1:5000');
      try {
        await defaultClient.getJson('/api/health');
        _client = defaultClient;
        lastError = null;
        return true;
      } catch (_) {
        // fall through and try to start it
      }

      if (!allowStart) {
        lastError = '未连接 Python 服务';
        return false;
      }

      final root = _findProjectRoot();
      if (root == null) {
        lastError = '未找到项目目录，无法定位 server.py';
        return false;
      }

      final python = _findPython(root);
      final sep = Platform.pathSeparator;
      var serverFile = File('$root${sep}server.py');
      if (!serverFile.existsSync()) {
        serverFile = File('$root${sep}text_server.py');
      }
      if (!serverFile.existsSync()) {
        lastError = '未找到 server.py 或 text_server.py（项目根目录）';
        return false;
      }
      final port = 8029;

      // final port = await _findFreePort();
      // if (port == null) {
      //   lastError = '没有可用端口启动 Python 服务';
      //   return false;
      // }

      _process = await Process.start(python, [
       serverFile.path,
       '--port',
       '$port',
      ], includeParentEnvironment: true);

      //_process = await Process.start(python, [
      //  serverFile.path,
      //  '--port',
      //  '$port',
      //], includeParentEnvironment: true);
      _process!.stdout
          .transform(Utf8Decoder(allowMalformed: true))
          .listen((data) => _logPython('[python]', data));
      _process!.stderr
          .transform(Utf8Decoder(allowMalformed: true))
          .listen((data) => _logPython('[python:err]', data));

      final candidate = Connect('http://127.0.0.1:$port');
      for (var i = 0; i < 40; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (_process == null) break;
        try {
          await candidate.getJson('/api/health');
          _client = candidate;
          lastError = null;
          return true;
        } catch (_) {
          // server still starting
        }
      }

      lastError = 'Python 服务启动超时';
      _process?.kill();
      _process = null;
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    } finally {
      _starting = false;
    }
  }

  /// Connect to a manually entered server URL.
  Future<bool> connectTo(String url) async {
    final c = Connect(url);
    try {
      await c.getJson('/api/health');
      _client = c;
      // If we previously auto-started a server, stop it when switching to a
      // manually provided server to avoid leaving an orphan process behind.
      _process?.kill();
      _process = null;
      lastError = null;
      return true;
    } catch (e) {
      lastError = '无法连接 $url: $e';
      return false;
    }
  }

  /// Stop the Python server.
  ///
  /// First sends an exit request to the running server via the `/api/shutdown`
  /// endpoint so the backend shuts down by itself, then kills the process this
  /// bridge spawned (if any) as a fallback. Shutdown is best-effort and
  /// non-blocking so that it does not delay app termination.
  Future<void> stop() async {
    final c = _client;
    if (c != null) {
      try {
        await c
            .post({}, path: '/api/shutdown')
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Best effort: if the request fails (e.g. server already down), just
        // fall back to killing the spawned process below.
      }
    }
    _process?.kill();
    _process = null;
    _client = null;
  }

  // ---------------------------------------------------------------------
  // API helpers
  // ---------------------------------------------------------------------
  Future<Map<String, dynamic>> downloadModels(
    Map<String, String> models,
  ) async {
    final c = await _requireClient();
    return c.postJson('/api/models/download', {'models': models});
  }

  Future<Map<String, dynamic>> processFile(
    String filePath, {
    Map<String, String>? modelPaths,
    Map<String, dynamic>? options,
  }) async {
    final c = await _requireClient();
    final body = <String, dynamic>{'file_path': filePath};
    if (modelPaths != null) {
      body['model_paths'] = modelPaths;
    }
    if (options != null) {
      body['options'] = options;
    }
    return c.postJson('/api/asr/process', body);
  }

  Future<Map<String, dynamic>> stopProcess() async {
    final c = await _requireClient();
    return c.postJson('/api/asr/stop', {});
  }

  Future<Map<String, dynamic>> generateSrt(
    String text,
    Map<String, dynamic> packedCache,
  ) async {
    final c = await _requireClient();
    return c.postJson('/api/asr/srt', {
      'result': text,
      'packed_cache': packedCache,
    });
  }

  Future<Map<String, dynamic>> getTask(String taskId) async {
    final c = await _requireClient();
    return c.getJson('/api/tasks/$taskId');
  }

  // ---------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------
  Future<Connect> _requireClient() async {
    final ok = await ensureConnected();
    if (!ok || _client == null) {
      throw ApiException(lastError ?? '未连接 Python 服务');
    }
    return _client!;
  }

  String? _findProjectRoot([String? start]) => findProjectRoot(start);

  String _findPython(String root) {
    final sep = Platform.pathSeparator;
    final windowsVenv = '$root${sep}.venv${sep}Scripts${sep}python.exe';
    final unixVenv = '$root${sep}.venv${sep}bin${sep}python';
    final runtimeW = '$root${sep}runtime${sep}python.exe';
    final runtimeU = '$root${sep}runtime${sep}python';

    if (Platform.isWindows && File(windowsVenv).existsSync()) {
      return windowsVenv;
    }
    if (!Platform.isWindows && File(unixVenv).existsSync()) {
      return unixVenv;
    }
    if (Platform.isWindows && File(runtimeW).existsSync()) {
      return runtimeW;
    }
    if (!Platform.isWindows && File(runtimeU).existsSync()) {
      return runtimeU;
    }
    final targetName = Platform.isWindows ? 'python.exe' : 'python3';
    try {
      final dir = Directory(root);
      if (dir.existsSync()) {
        final entities = dir.listSync(recursive: true, followLinks: false);
        for (final entity in entities) {
          if (entity is File && path.basename(entity.path) == targetName) {
            if (!entity.path.contains('${sep}.venv$sep')) {
              return entity.path;
            }
          }
        }
      }
    } catch (_) {
    }
    return Platform.isWindows ? 'python.exe' : 'python3';
  }

  Future<int?> _findFreePort() async {
    final random = Random();
    for (var i = 0; i < 10; i++) {
      final port = 5000 + random.nextInt(4000);
      if (await is_port_available(port)) {
        return port;
      }
    }
    return null;
  }

  void _logPython(String tag, String data) {
    final line = data.trim();
    if (line.isNotEmpty) {
      // ignore: avoid_print
      print('$tag $line');
    }
  }
}
