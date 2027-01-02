import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Image bytes and file name selected for AI menu extraction.
class MenuImageSourceFile extends Equatable {
  const MenuImageSourceFile({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  @override
  List<Object?> get props => [bytes, fileName];
}

/// PDF bytes and file name selected for menu inspection and extraction.
class MenuPdfSourceFile extends Equatable {
  const MenuPdfSourceFile({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  @override
  List<Object?> get props => [bytes, fileName];
}

/// Typed source returned by [showMenuSourcePickerSheet].
sealed class PickedMenuSource extends Equatable {
  const PickedMenuSource();
}

final class PickedMenuImages extends PickedMenuSource {
  const PickedMenuImages(this.files);

  final List<MenuImageSourceFile> files;

  @override
  List<Object?> get props => [files];
}

final class PickedMenuPdf extends PickedMenuSource {
  const PickedMenuPdf(this.file);

  final MenuPdfSourceFile file;

  @override
  List<Object?> get props => [file];
}
