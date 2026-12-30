import 'package:material_ui/material_ui.dart';

typedef TimeChangeListener = void Function(TimeOfDay selectedTime);
typedef TimeSlotChangeListener = void Function(
  TimeOfDay startTime,
  TimeOfDay endTime,
);
