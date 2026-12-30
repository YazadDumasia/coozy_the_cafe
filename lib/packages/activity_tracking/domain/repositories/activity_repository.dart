import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/activity_tracking_models.dart';

abstract class ActivityRepository {
  Stream<int> watchActivityTicker();

  Future<Either<Failure, ActivityActorContext>> resolveActorContext();

  Future<Either<Failure, List<ActivityUserProfileSummary>>> getSelectableUsers({
    required ActivityActorContext viewer,
  });

  Future<Either<Failure, ActivityPageResult>> getLogsPage({
    required ActivityFilter filter,
    required int limit,
    required int offset,
    bool syncFromRemote = false,
  });

  Future<Either<Failure, UserActivityLogEntity>> recordActivity(
    RecordActivityInput input,
  );

  Future<Either<Failure, Unit>> deleteLog({
    required int id,
    required String hashId,
  });

  Future<Either<Failure, int>> purgeLogs({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
    bool confirmAll = false,
  });

  Future<Either<Failure, Unit>> syncPendingLogs();
}
