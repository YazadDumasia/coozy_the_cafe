import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../../domain/entities/sold_out_board_models.dart';
import '../../domain/repositories/sold_out_board_repository.dart';
import '../datasources/sold_out_board_local_data_source.dart';

class SoldOutBoardRepositoryImpl implements SoldOutBoardRepository {
  final SoldOutBoardLocalDataSource localDataSource;

  const SoldOutBoardRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, SoldOutCatalogBundle>> getCatalog() async {
    try {
      final result = await localDataSource.getCatalog();
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> setMenuItemAvailability({
    required int menuItemId,
    required bool isAvailable,
  }) async {
    try {
      final result = await localDataSource.setMenuItemAvailability(
        menuItemId: menuItemId,
        isAvailable: isAvailable,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> setVariationAvailability({
    required int variationId,
    required bool isAvailable,
  }) async {
    try {
      final result = await localDataSource.setVariationAvailability(
        variationId: variationId,
        isAvailable: isAvailable,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> markAllAvailableToday() async {
    try {
      final result = await localDataSource.markAllAvailableToday();
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
