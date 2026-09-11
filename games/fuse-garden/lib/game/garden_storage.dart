export 'garden_storage_stub.dart'
    if (dart.library.io) 'garden_storage_native.dart'
    if (dart.library.html) 'garden_storage_web.dart';
