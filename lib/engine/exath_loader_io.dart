library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

final class _CLineResult extends Struct {
  @Int32()
  external int isExpression;
  external Pointer<Utf8> expression;
  @Double()
  external double re;
  @Double()
  external double im;
  @Int32()
  external int isComplex;
  @Int32()
  external int isError;
  external Pointer<Utf8> errorMsg;
}

final class _CSession extends Opaque {}

DynamicLibrary? _tryOpenExath() {
  final override = Platform.environment['EXATH_LIB'];
  if (override != null && override.isNotEmpty) {
    try {
      return DynamicLibrary.open(override);
    } catch (_) {}
  }

  try {
    if (Platform.isIOS) return DynamicLibrary.process();
    if (Platform.isMacOS) return DynamicLibrary.open('libexath_engine_ffi.dylib');
    if (Platform.isWindows) return DynamicLibrary.open('exath_engine_ffi.dll');
    return DynamicLibrary.open('libexath_engine_ffi.so');
  } catch (_) {
    final rel = Platform.isWindows
        ? 'windows/exath_engine_ffi.dll'
        : Platform.isMacOS
            ? 'macos/Frameworks/libexath_engine_ffi.dylib'
            : 'linux/libexath_engine_ffi.so';

    // 1. Try Isolate package resolution (available in JIT Dart VM).
    try {
      final pkgUri = Isolate.resolvePackageUriSync(
        Uri.parse('package:exath_engine/exath_engine.dart'),
      );
      if (pkgUri != null) {
        final path = pkgUri.resolve('../$rel').toFilePath();
        if (File(path).existsSync()) {
          return DynamicLibrary.open(path);
        }
      }
    } catch (_) {}

    // 2. Try .dart_tool/package_config.json from current working directory (flutter test).
    try {
      var dir = Directory.current;
      for (var i = 0; i < 4; i++) {
        final cfg = File('${dir.path}${Platform.pathSeparator}.dart_tool${Platform.pathSeparator}package_config.json');
        if (cfg.existsSync()) {
          final parsed = jsonDecode(cfg.readAsStringSync()) as Map<String, dynamic>;
          final packages = parsed['packages'] as List<dynamic>? ?? const [];
          for (final entry in packages) {
            if (entry is Map && entry['name'] == 'exath_engine') {
              final rootUriStr = entry['rootUri'] as String?;
              if (rootUriStr != null) {
                final rootUri = Uri.parse(rootUriStr.endsWith('/') ? rootUriStr : '$rootUriStr/');
                final resolvedRoot = rootUri.isAbsolute ? rootUri : cfg.parent.uri.resolveUri(rootUri);
                final dllPath = resolvedRoot.resolve(rel).toFilePath();
                if (File(dllPath).existsSync()) {
                  return DynamicLibrary.open(dllPath);
                }
              }
            }
          }
          break;
        }
        if (dir.parent.path == dir.path) break;
        dir = dir.parent;
      }
    } catch (_) {}
  }
  return null;
}

class _ExathBindings {
  final Pointer<_CSession> Function(int) sessionNew;
  final void Function(Pointer<_CSession>) sessionFree;
  final _CLineResult Function(Pointer<_CSession>, Pointer<Utf8>) sessionEvalLine;
  final void Function(Pointer<Utf8>) freeString;

  _ExathBindings(DynamicLibrary lib)
      : sessionNew = lib.lookupFunction<Pointer<_CSession> Function(Int32),
            Pointer<_CSession> Function(int)>('exath_session_new'),
        sessionFree = lib.lookupFunction<Void Function(Pointer<_CSession>),
            void Function(Pointer<_CSession>)>('exath_session_free'),
        sessionEvalLine = lib.lookupFunction<
            _CLineResult Function(Pointer<_CSession>, Pointer<Utf8>),
            _CLineResult Function(
                Pointer<_CSession>, Pointer<Utf8>)>('exath_session_eval_line'),
        freeString = lib.lookupFunction<Void Function(Pointer<Utf8>),
            void Function(Pointer<Utf8>)>('exath_free_string');
}

_ExathBindings? _bindingsCache;
bool _bindingsAttempted = false;

_ExathBindings? _getBindings() {
  if (!_bindingsAttempted) {
    _bindingsAttempted = true;
    final lib = _tryOpenExath();
    if (lib != null) {
      _bindingsCache = _ExathBindings(lib);
    }
  }
  return _bindingsCache;
}

Future<void> ensureCasInitialized() async {
  _getBindings();
}

bool get isExathAvailable => _getBindings() != null;

/// Evaluate a single CAS line in a clean temporary session so variables never leak.
({bool isExpression, String? expression, double re, double im})? evalCasLine(
  String line, {
  int angleCode = 1,
}) {
  final b = _getBindings();
  if (b == null) return null;
  final session = b.sessionNew(angleCode);
  final ptr = line.toNativeUtf8();
  try {
    final res = b.sessionEvalLine(session, ptr);
    if (res.isError != 0) {
      if (res.errorMsg != nullptr) b.freeString(res.errorMsg);
      return null;
    }
    if (res.isExpression != 0) {
      final s = res.expression == nullptr ? '' : res.expression.toDartString();
      if (res.expression != nullptr) b.freeString(res.expression);
      return (isExpression: true, expression: s, re: 0.0, im: 0.0);
    }
    return (isExpression: false, expression: null, re: res.re, im: res.im);
  } finally {
    malloc.free(ptr);
    b.sessionFree(session);
  }
}
