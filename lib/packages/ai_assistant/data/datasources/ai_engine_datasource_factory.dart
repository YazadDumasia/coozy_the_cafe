import 'ai_engine_datasource.dart';
import 'ai_engine_datasource_stub.dart'
    if (dart.library.io) 'ai_engine_datasource_io.dart'
    if (dart.library.js_interop) 'ai_engine_datasource_web.dart';

AiEngineDataSource createAiEngineDataSource() =>
    createPlatformAiEngineDataSource();
