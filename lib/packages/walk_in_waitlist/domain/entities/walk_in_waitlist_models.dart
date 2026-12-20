import 'package:equatable/equatable.dart';

enum WaitlistEntryStatus {
  waiting('waiting'),
  notified('notified'),
  seated('seated'),
  completed('completed'),
  cancelled('cancelled'),
  noShow('no_show');

  final String dbValue;
  const WaitlistEntryStatus(this.dbValue);

  static WaitlistEntryStatus fromDb(String? value) {
    for (final item in WaitlistEntryStatus.values) {
      if (item.dbValue == value) return item;
    }
    return WaitlistEntryStatus.waiting;
  }
}

enum WaitlistStatusFilter { waiting, seated, history, all }

enum SeatingPreference {
  any('any'),
  indoor('indoor'),
  outdoor('outdoor'),
  window('window'),
  quiet('quiet');

  final String dbValue;
  const SeatingPreference(this.dbValue);

  static SeatingPreference fromDb(String? value) {
    for (final item in SeatingPreference.values) {
      if (item.dbValue == value) return item;
    }
    return SeatingPreference.any;
  }
}

class WaitlistEntryEntity extends Equatable {
  final int id;
  final String hashId;
  final String guestName;
  final int partySize;
  final String? phoneNumber;
  final SeatingPreference seatingPreference;
  final String? notes;
  final WaitlistEntryStatus status;
  final int? assignedTableId;
  final String? assignedTableName;
  final DateTime joinedAt;
  final DateTime? seatedAt;
  final DateTime? modificationDate;

  const WaitlistEntryEntity({
    required this.id,
    required this.hashId,
    required this.guestName,
    required this.partySize,
    this.phoneNumber,
    this.seatingPreference = SeatingPreference.any,
    this.notes,
    this.status = WaitlistEntryStatus.waiting,
    this.assignedTableId,
    this.assignedTableName,
    required this.joinedAt,
    this.seatedAt,
    this.modificationDate,
  });

  bool get isWaiting =>
      status == WaitlistEntryStatus.waiting ||
      status == WaitlistEntryStatus.notified;

  bool get isNotified => status == WaitlistEntryStatus.notified;

  bool get isSeated => status == WaitlistEntryStatus.seated;

  bool get isCompleted => status == WaitlistEntryStatus.completed;

  Duration waitDurationAt(DateTime now) {
    final end = seatedAt ?? modificationDate;
    final reference = (isWaiting || end == null) ? now : end;
    final diff = reference.difference(joinedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  List<Object?> get props => [
    id,
    hashId,
    guestName,
    partySize,
    phoneNumber,
    seatingPreference,
    notes,
    status,
    assignedTableId,
    assignedTableName,
    joinedAt,
    seatedAt,
    modificationDate,
  ];
}
