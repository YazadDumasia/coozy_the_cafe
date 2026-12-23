import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

// --- REAL-WORLD CAFE SIMULATION REPOSITORY ---
class CafeSimulationSyncRepository implements SyncRepository {
  SyncStatus currentStatus = const SyncStatus();
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  int syncInterval = 15;
  final List<SyncMutationDto> outboxQueue = [];
  final List<Map<String, dynamic>> serverCommittedOrders = [];
  final List<Map<String, dynamic>> serverCommittedInvoices = [];

  bool isCafeWifiConnected = true;
  bool isServerDown = false;

  void updateConnection(bool connected) {
    isCafeWifiConnected = connected;
    emitStatus(currentStatus.copyWith(isOnline: connected));
  }

  void emitStatus(SyncStatus status) {
    currentStatus = status;
    _statusController.add(status);
  }

  @override
  Stream<SyncStatus> get syncStatusStream => _statusController.stream;

  @override
  Future<SyncStatus> getCurrentStatus() async => currentStatus;

  @override
  Future<Either<Failure, int>> enqueueMutation({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) async {
    final id = outboxQueue.length + 1;
    final mutation = SyncMutationDto(
      id: id,
      entityType: entityType,
      operation: operation,
      recordHashId: recordHashId,
      payload: payload,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    outboxQueue.add(mutation);
    emitStatus(currentStatus.copyWith(pendingCount: outboxQueue.length));
    return Right(id);
  }

  @override
  Future<Either<Failure, SyncResult>> performFullSnapshotSync({
    void Function(double progress, String status)? onProgress,
  }) async {
    if (!isCafeWifiConnected) {
      return Left(const NoInternetFailure(message: 'Cafe Wi-Fi is offline.'));
    }
    if (isServerDown) {
      return Left(
        const ServerFailure(
          message: 'Central Cloud Server (503 Service Unavailable).',
        ),
      );
    }

    onProgress?.call(0.5, 'Pulling latest global menu, tables & staff...');
    emitStatus(
      currentStatus.copyWith(
        isSyncing: false,
        lastSyncTime: DateTime.now().toUtc(),
      ),
    );

    return Right(
      SyncResult(
        isSuccess: true,
        processedCount: 150,
        message: 'Successfully refreshed full global cafe snapshot',
        timestamp: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<Either<Failure, SyncResult>> flushSyncQueue() async {
    if (!isCafeWifiConnected) {
      return Left(
        const NoInternetFailure(
          message: 'Cannot flush outbox while cafe router is disconnected.',
        ),
      );
    }
    if (isServerDown) {
      return Left(
        const ServerFailure(message: 'Central backend server timed out.'),
      );
    }

    final count = outboxQueue.length;
    for (final mutation in outboxQueue) {
      if (mutation.entityType == 'orders') {
        serverCommittedOrders.add(mutation.payload);
      } else if (mutation.entityType == 'invoices') {
        serverCommittedInvoices.add(mutation.payload);
      }
    }
    outboxQueue.clear();

    emitStatus(
      currentStatus.copyWith(
        pendingCount: 0,
        isSyncing: false,
        lastSyncTime: DateTime.now().toUtc(),
      ),
    );

    return Right(
      SyncResult(
        isSuccess: true,
        processedCount: count,
        message:
            'All $count offline cafe operations successfully committed to server',
        timestamp: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<int> getSyncIntervalMinutes() async => syncInterval;

  @override
  Future<void> setSyncIntervalMinutes(int minutes) async {
    syncInterval = minutes;
  }

  @override
  Future<List<SyncMutationDto>> getFailedMutations({int limit = 100}) async =>
      outboxQueue
          .where((mutation) => mutation.status == 'FAILED')
          .take(limit)
          .toList();

  @override
  Future<bool> retryFailedMutation(int id) async {
    final index = outboxQueue.indexWhere((mutation) => mutation.id == id);
    if (index == -1) return false;
    return true;
  }

  @override
  Future<bool> discardFailedMutation(int id) async {
    final index = outboxQueue.indexWhere((mutation) => mutation.id == id);
    if (index == -1) return false;
    outboxQueue.removeAt(index);
    return true;
  }

  void dispose() {
    _statusController.close();
  }
}

void main() {
  group('Real-Time Cafe Scenario 1: Waiter Taking Orders During Complete Wi-Fi Outage', () {
    late CafeSimulationSyncRepository cafeRepo;
    late EnqueueMutationUseCase enqueueMutationUseCase;
    late FlushSyncQueueUseCase flushSyncQueueUseCase;

    setUp(() {
      cafeRepo = CafeSimulationSyncRepository();
      enqueueMutationUseCase = EnqueueMutationUseCase(cafeRepo);
      flushSyncQueueUseCase = FlushSyncQueueUseCase(cafeRepo);
    });

    tearDown(() {
      cafeRepo.dispose();
    });

    test('Waiter takes orders offline; app saves to Outbox without blocking; auto-flushes when Wi-Fi returns', () async {
      // 1. Cafe internet cuts off
      cafeRepo.updateConnection(false);
      expect(cafeRepo.currentStatus.isOnline, isFalse);

      // 2. Customer sits at Table 4 and orders "2x Caffe Latte" + "1x Blueberry Muffin"
      final orderResult = await enqueueMutationUseCase(
        entityType: 'orders',
        operation: SyncOperationType.create,
        recordHashId: 'ord_table4_uuid_101',
        payload: {
          'orderId': 101,
          'tableNumber': 'T-04',
          'waiterName': 'Alex Smith',
          'items': [
            {'itemName': 'Caffe Latte', 'quantity': 2, 'unitPrice': 4.50},
            {'itemName': 'Blueberry Muffin', 'quantity': 1, 'unitPrice': 3.50},
          ],
          'grandTotal': 12.50,
          'status': 'completed',
          'orderTime': '2026-11-20T10:15:00Z',
        },
      );

      // Verify order is safely accepted in local outbox
      expect(orderResult.isRight(), isTrue);
      expect(cafeRepo.outboxQueue.length, equals(1));
      expect(cafeRepo.currentStatus.pendingCount, equals(1));

      // 3. Trying to flush immediately fails with NoInternetFailure (zero data loss)
      final offlineFlushResult = await flushSyncQueueUseCase();
      expect(offlineFlushResult.isLeft(), isTrue);
      expect(
        cafeRepo.outboxQueue.length,
        equals(1),
      ); // Still safely preserved in local SQLite

      // 4. Cafe Wi-Fi reconnects 10 minutes later
      cafeRepo.updateConnection(true);
      expect(cafeRepo.currentStatus.isOnline, isTrue);

      // 5. Background sync worker automatically flushes
      final onlineFlushResult = await flushSyncQueueUseCase();
      expect(onlineFlushResult.isRight(), isTrue);
      expect(cafeRepo.outboxQueue.isEmpty, isTrue);
      expect(cafeRepo.serverCommittedOrders.length, equals(1));
      expect(
        cafeRepo.serverCommittedOrders.first['tableNumber'],
        equals('T-04'),
      );
      expect(cafeRepo.serverCommittedOrders.first['grandTotal'], equals(12.50));
    });
  });

  group('Real-Time Cafe Scenario 2: High-Volume Lunch Rush Chunking (60 Orders in 3 Batches of 20)', () {
    test(
      'Chunks 60 lunch orders into exactly 3 batches of 20 with chunk metadata',
      () {
        const totalLunchOrders = 60;
        const batchSize = 20;

        final allOrders = List.generate(totalLunchOrders, (i) {
          return {
            'orderId': 200 + i,
            'hashId': 'ord_rush_uuid_$i',
            'customerName': 'Guest #$i',
            'grandTotal': 15.00 + (i * 0.5),
          };
        });

        final totalChunks = (allOrders.length / batchSize).ceil();
        expect(totalChunks, equals(3));

        final chunkRequests = <SyncChunkedOrdersRequest>[];
        for (int i = 0; i < allOrders.length; i += batchSize) {
          final chunkItems = allOrders.sublist(i, i + batchSize);
          final chunkIndex = (i ~/ batchSize) + 1;

          chunkRequests.add(
            SyncChunkedOrdersRequest(
              cafeId: 'coozy_cafe_downtown',
              deviceId: 'pos_counter_01',
              batchSessionId: 'sess_lunch_rush_101',
              chunkIndex: chunkIndex,
              totalChunks: totalChunks,
              batchSize: batchSize,
              isLastBatch: (i + batchSize) >= allOrders.length,
              mutationIds: List.generate(
                chunkItems.length,
                (index) => i + index + 1,
              ),
              orders: chunkItems,
            ),
          );
        }

        // Verify Chunk 1
        expect(chunkRequests[0].chunkIndex, equals(1));
        expect(chunkRequests[0].orders.length, equals(20));
        expect(chunkRequests[0].isLastBatch, isFalse);
        expect(chunkRequests[0].toJson()['mutationIds'], hasLength(20));

        // Verify Chunk 2
        expect(chunkRequests[1].chunkIndex, equals(2));
        expect(chunkRequests[1].orders.length, equals(20));
        expect(chunkRequests[1].isLastBatch, isFalse);

        // Verify Chunk 3 (Final Batch)
        expect(chunkRequests[2].chunkIndex, equals(3));
        expect(chunkRequests[2].orders.length, equals(20));
        expect(chunkRequests[2].isLastBatch, isTrue);
      },
    );
  });

  group('Real-Time Cafe Scenario 3: Manager Drag-and-Drop Category & Table Reordering', () {
    late CafeSimulationSyncRepository cafeRepo;
    late EnqueueMutationUseCase enqueueMutationUseCase;

    setUp(() {
      cafeRepo = CafeSimulationSyncRepository();
      enqueueMutationUseCase = EnqueueMutationUseCase(cafeRepo);
    });

    tearDown(() {
      cafeRepo.dispose();
    });

    test('Manager rearranges menu category tabs on tablet; sent as atomic batch sequence without index collisions', () async {
      // Manager reorders: 1: Breakfast, 2: Hot Coffee, 3: Cold Drinks, 4: Desserts
      final reorderResult = await enqueueMutationUseCase(
        entityType: 'menu_categories',
        operation: SyncOperationType.reorder,
        payload: {
          'items': [
            {'id': 3, 'name': 'Breakfast Specials', 'position': 1},
            {'id': 1, 'name': 'Hot Coffee & Espresso', 'position': 2},
            {'id': 4, 'name': 'Iced Drinks & Frappes', 'position': 3},
            {'id': 2, 'name': 'Bakery & Pastries', 'position': 4},
          ],
        },
      );

      expect(reorderResult.isRight(), isTrue);
      expect(cafeRepo.outboxQueue.length, equals(1));

      final mutation = cafeRepo.outboxQueue.first;
      expect(mutation.operation, equals(SyncOperationType.reorder));
      final items = mutation.payload['items'] as List;
      expect(items.length, equals(4));
      expect(items.first['name'], equals('Breakfast Specials'));
      expect(items.first['position'], equals(1));
    });

    test(
      'Manager shifts dining floor layout; dining tables reordered atomically',
      () async {
        final tableReorderResult = await enqueueMutationUseCase(
          entityType: 'table_info',
          operation: SyncOperationType.reorder,
          payload: {
            'items': [
              {'id': 10, 'tableNo': 'VIP-1', 'sortOrderIndex': 1},
              {'id': 1, 'tableNo': 'T-01', 'sortOrderIndex': 2},
              {'id': 2, 'tableNo': 'T-02', 'sortOrderIndex': 3},
            ],
          },
        );

        expect(tableReorderResult.isRight(), isTrue);
        final mutation = cafeRepo.outboxQueue.first;
        expect(mutation.entityType, equals('table_info'));
        expect(mutation.operation, equals(SyncOperationType.reorder));
        final items = mutation.payload['items'] as List;
        expect(items.first['tableNo'], equals('VIP-1'));
        expect(items.first['sortOrderIndex'], equals(1));
      },
    );
  });

  group(
    'Real-Time Cafe Scenario 4: Hostess Booking & Canceling Table Reservations',
    () {
      late CafeSimulationSyncRepository cafeRepo;
      late EnqueueMutationUseCase enqueueMutationUseCase;

      setUp(() {
        cafeRepo = CafeSimulationSyncRepository();
        enqueueMutationUseCase = EnqueueMutationUseCase(cafeRepo);
      });

      tearDown(() {
        cafeRepo.dispose();
      });

      test('Hostess reserves Table 2 for 4 guests for birthday dinner, then cancels; lifecycle mutations recorded', () async {
        // 1. Create reservation
        await enqueueMutationUseCase(
          entityType: 'reservations',
          operation: SyncOperationType.create,
          recordHashId: 'res_bday_uuid_789',
          payload: {
            'id': 55,
            'customerName': 'Emma Watson',
            'phoneNumber': '9876543210',
            'tableId': 2,
            'numberOfPeople': 4,
            'reservationDateTime': '2026-11-20T19:30:00Z',
            'occasion': 'Birthday Celebration',
            'status': 1, // Confirmed
          },
        );

        // 2. Customer calls to cancel reservation
        await enqueueMutationUseCase(
          entityType: 'reservations',
          operation: SyncOperationType.update,
          recordHashId: 'res_bday_uuid_789',
          payload: {
            'id': 55,
            'status': 3, // Cancelled
            'notes': 'Customer requested cancellation due to travel delay',
          },
        );

        expect(cafeRepo.outboxQueue.length, equals(2));
        expect(
          cafeRepo.outboxQueue[0].operation,
          equals(SyncOperationType.create),
        );
        expect(
          cafeRepo.outboxQueue[1].operation,
          equals(SyncOperationType.update),
        );
        expect(cafeRepo.outboxQueue[1].payload['status'], equals(3));
      });
    },
  );

  group('Real-Time Cafe Scenario 5: Staff Clock-In / Attendance Logging', () {
    late CafeSimulationSyncRepository cafeRepo;
    late EnqueueMutationUseCase enqueueMutationUseCase;

    setUp(() {
      cafeRepo = CafeSimulationSyncRepository();
      enqueueMutationUseCase = EnqueueMutationUseCase(cafeRepo);
    });

    tearDown(() {
      cafeRepo.dispose();
    });

    test(
      'Barista clocks in at 07:58 AM; attendance mutation queued safely',
      () async {
        final clockInResult = await enqueueMutationUseCase(
          entityType: 'attendance',
          operation: SyncOperationType.create,
          recordHashId: 'att_alex_20261120',
          payload: {
            'employeeId': 1,
            'employeeName': 'Alex Smith',
            'role': 'Barista',
            'date': '2026-11-20',
            'inTime': '07:58:12',
            'currentStatus': 'present',
          },
        );

        expect(clockInResult.isRight(), isTrue);
        expect(cafeRepo.outboxQueue.length, equals(1));
        expect(
          cafeRepo.outboxQueue.first.payload['employeeName'],
          equals('Alex Smith'),
        );
        expect(
          cafeRepo.outboxQueue.first.payload['inTime'],
          equals('07:58:12'),
        );
      },
    );
  });

  group(
    'Real-Time Cafe Scenario 6: Morning Opening Staff Login Snapshot Sync',
    () {
      late CafeSimulationSyncRepository cafeRepo;
      late PerformFullSyncUseCase performFullSyncUseCase;
      late SyncBloc syncBloc;

      setUp(() {
        cafeRepo = CafeSimulationSyncRepository();
        performFullSyncUseCase = PerformFullSyncUseCase(cafeRepo);

        syncBloc = SyncBloc(
          performFullSyncUseCase: performFullSyncUseCase,
          flushSyncQueueUseCase: FlushSyncQueueUseCase(cafeRepo),
          getSyncStatusStreamUseCase: GetSyncStatusStreamUseCase(cafeRepo),
          syncRepository: cafeRepo,
        );
      });

      tearDown(() {
        syncBloc.close();
        cafeRepo.dispose();
      });

      test('Staff logs in at 7:00 AM; SyncBloc triggers snapshot download to ensure latest global menu & pricing', () async {
        await Future.delayed(const Duration(milliseconds: 50));

        // Staff logs in -> triggers full snapshot
        syncBloc.add(const TriggerFullSyncEvent());
        await Future.delayed(const Duration(milliseconds: 50));

        expect(cafeRepo.currentStatus.lastSyncTime, isNotNull);
        expect(syncBloc.state.status.lastError, isNull);
      });
    },
  );
}
