library;

export 'exath_loader_stub.dart'
    if (dart.library.ffi) 'exath_loader_io.dart'
    if (dart.library.js_interop) 'exath_loader_web.dart';
