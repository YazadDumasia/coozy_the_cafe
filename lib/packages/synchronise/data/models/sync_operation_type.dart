enum SyncOperationType {
  create('CREATE'),
  update('UPDATE'),
  delete('DELETE'),
  reorder('REORDER');

  final String nameString;
  const SyncOperationType(this.nameString);

  static SyncOperationType fromString(String str) {
    switch (str.toUpperCase()) {
      case 'CREATE':
        return SyncOperationType.create;
      case 'UPDATE':
        return SyncOperationType.update;
      case 'DELETE':
        return SyncOperationType.delete;
      case 'REORDER':
        return SyncOperationType.reorder;
      default:
        return SyncOperationType.update;
    }
  }
}
