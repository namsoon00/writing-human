import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';

import '../data/library_controller.dart';
import '../data/shelf_placements.dart';

Future<void> saveShelfMove(
  BuildContext context,
  LibraryController controller,
  String id,
  ShelfDestination destination,
) async {
  if (controller.saving || controller.saveError != null) return;
  final previous = resolveShelfPlacements(controller.library);
  final next = moveShelfBook(previous, id, destination);
  if (next == null) return;

  controller.saveShelfPlacements(next);
  await controller.settled;
  if (!context.mounted ||
      controller.saveError != null ||
      ModalRoute.isCurrentOf(context) == false ||
      !mapEquals(next, resolveShelfPlacements(controller.library))) {
    return;
  }
  showShelfUndo(context, '책을 옮겼어요', () {
    if (context.mounted &&
        ModalRoute.isCurrentOf(context) != false &&
        !controller.saving &&
        controller.saveError == null &&
        mapEquals(next, resolveShelfPlacements(controller.library))) {
      controller.saveShelfPlacements(previous);
    }
  });
}

void showShelfUndo(BuildContext context, String message, VoidCallback undo) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 5),
      persist: false,
      action: SnackBarAction(label: '되돌리기', onPressed: undo),
    ),
  );
}
