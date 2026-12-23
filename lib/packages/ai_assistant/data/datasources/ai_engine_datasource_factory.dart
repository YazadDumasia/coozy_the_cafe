import 'ai_engine_datasource.dart';
import 'ai_engine_datasource_stub.dart'
    if (dart.library.io) 'ai_engine_datasource_io.dart';

AiEngineDataSource createAiEngineDataSource() =>
    createPlatformAiEngineDataSource();
