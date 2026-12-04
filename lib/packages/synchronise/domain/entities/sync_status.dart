class SyncStatus {
  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final DateTime? lastSyncTime;
  final String? lastError;
  final double? progress;
  final String? currentAction;

  const SyncStatus({
    this.isOnline = true,
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncTime,
    this.lastError,
    this.progress,
    this.currentAction,
  });

  SyncStatus copyWith({
    bool? isOnline,
    bool? isSyncing,
    int? pendingCount,
    DateTime? lastSyncTime,
    String? lastError,
    bool clearLastError = false,
    double? progress,
    String? currentAction,
  }) {
    return SyncStatus(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      progress: progress ?? this.progress,
      currentAction: currentAction ?? this.currentAction,
    );
  }
}

class SyncResult {
  final bool isSuccess;
  final int processedCount;
  final int failedCount;
  final String message;
  final DateTime timestamp;

  const SyncResult({
    required this.isSuccess,
    this.processedCount = 0,
    this.failedCount = 0,
    required this.message,
    required this.timestamp,
  });
}
