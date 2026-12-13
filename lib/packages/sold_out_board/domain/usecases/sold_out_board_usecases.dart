import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/sold_out_board_models.dart';
import '../repositories/sold_out_board_repository.dart';

class GetSoldOutCatalogUseCase {
  final SoldOutBoardRepository repository;

  const GetSoldOutCatalogUseCase(this.repository);

  Future<Either<Failure, SoldOutCatalogBundle>> call() {
    return repository.getCatalog();
  }
}

class SetMenuItemAvailabilityUseCase {
  final SoldOutBoardRepository repository;

  const SetMenuItemAvailabilityUseCase(this.repository);

  Future<Either<Failure, bool>> call({
    required int menuItemId,
    required bool isAvailable,
  }) {
    return repository.setMenuItemAvailability(
      menuItemId: menuItemId,
      isAvailable: isAvailable,
    );
  }
}

class SetVariationAvailabilityUseCase {
  final SoldOutBoardRepository repository;

  const SetVariationAvailabilityUseCase(this.repository);

  Future<Either<Failure, bool>> call({
    required int variationId,
    required bool isAvailable,
  }) {
    return repository.setVariationAvailability(
      variationId: variationId,
      isAvailable: isAvailable,
    );
  }
}

class MarkAllMenuItemsAvailableUseCase {
  final SoldOutBoardRepository repository;

  const MarkAllMenuItemsAvailableUseCase(this.repository);

  Future<Either<Failure, int>> call() {
    return repository.markAllAvailableToday();
  }
}
