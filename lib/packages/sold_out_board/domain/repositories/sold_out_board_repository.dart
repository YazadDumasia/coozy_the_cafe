import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/sold_out_board_models.dart';

abstract class SoldOutBoardRepository {
  Future<Either<Failure, SoldOutCatalogBundle>> getCatalog();

  Future<Either<Failure, bool>> setMenuItemAvailability({
    required int menuItemId,
    required bool isAvailable,
  });

  Future<Either<Failure, bool>> setVariationAvailability({
    required int variationId,
    required bool isAvailable,
  });

  Future<Either<Failure, int>> markAllAvailableToday();
}
