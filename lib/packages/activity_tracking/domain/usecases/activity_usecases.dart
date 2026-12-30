import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../entities/activity_tracking_models.dart';
import '../repositories/activity_repository.dart';

class WatchActivityTickerUseCase {
  WatchActivityTickerUseCase(this._repository);

  final ActivityRepository _repository;

  Stream<int> call() => _repository.watchActivityTicker();
}

class ResolveActivityActorUseCase
    implements UseCase<ActivityActorContext, NoParams> {
  ResolveActivityActorUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, ActivityActorContext>> call(NoParams params) {
    return _repository.resolveActorContext();
  }
}

class GetSelectableActivityUsersUseCase
    implements UseCase<List<ActivityUserProfileSummary>, ActivityActorContext> {
  GetSelectableActivityUsersUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, List<ActivityUserProfileSummary>>> call(
    ActivityActorContext viewer,
  ) {
    return _repository.getSelectableUsers(viewer: viewer);
  }
}

class GetActivityLogsPageParams extends Equatable {
  const GetActivityLogsPageParams({
    required this.filter,
    this.limit = 50,
    this.offset = 0,
    this.syncFromRemote = false,
  });

  final ActivityFilter filter;
  final int limit;
  final int offset;
  final bool syncFromRemote;

  @override
  List<Object?> get props => [filter, limit, offset, syncFromRemote];
}

class GetActivityLogsPageUseCase
    implements UseCase<ActivityPageResult, GetActivityLogsPageParams> {
  GetActivityLogsPageUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, ActivityPageResult>> call(
    GetActivityLogsPageParams params,
  ) {
    return _repository.getLogsPage(
      filter: params.filter,
      limit: params.limit,
      offset: params.offset,
      syncFromRemote: params.syncFromRemote,
    );
  }
}

class RecordUserActivityUseCase
    implements UseCase<UserActivityLogEntity, RecordActivityInput> {
  RecordUserActivityUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, UserActivityLogEntity>> call(
    RecordActivityInput params,
  ) {
    return _repository.recordActivity(params);
  }
}

class DeleteActivityLogParams extends Equatable {
  const DeleteActivityLogParams({required this.id, required this.hashId});

  final int id;
  final String hashId;

  @override
  List<Object?> get props => [id, hashId];
}

class DeleteActivityLogUseCase
    implements UseCase<Unit, DeleteActivityLogParams> {
  DeleteActivityLogUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(DeleteActivityLogParams params) {
    return _repository.deleteLog(id: params.id, hashId: params.hashId);
  }
}

class PurgeActivityLogsParams extends Equatable {
  const PurgeActivityLogsParams({
    this.beforeDayKey,
    this.fromDayKey,
    this.toDayKey,
    this.confirmAll = false,
  });

  final String? beforeDayKey;
  final String? fromDayKey;
  final String? toDayKey;
  final bool confirmAll;

  @override
  List<Object?> get props => [beforeDayKey, fromDayKey, toDayKey, confirmAll];
}

class PurgeActivityLogsUseCase
    implements UseCase<int, PurgeActivityLogsParams> {
  PurgeActivityLogsUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, int>> call(PurgeActivityLogsParams params) {
    return _repository.purgeLogs(
      beforeDayKey: params.beforeDayKey,
      fromDayKey: params.fromDayKey,
      toDayKey: params.toDayKey,
      confirmAll: params.confirmAll,
    );
  }
}

class SyncActivityLogsUseCase implements UseCase<Unit, NoParams> {
  SyncActivityLogsUseCase(this._repository);

  final ActivityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.syncPendingLogs();
  }
}
