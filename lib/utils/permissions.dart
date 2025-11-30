import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> requestPhotoPermission(Function callback) async {
  var status = await Permission.photos.status;

  if (status.isDenied) {
    // Request permission
    status = await Permission.photos.request();
  }

  if (status.isGranted) {
    callback();
  } else if (status.isPermanentlyDenied) {
    // Open app settings if permission is permanently denied
    openAppSettings();
  } else {
    if (kDebugMode) {
      print("Photo access denied");
    }
  }
}

Future<void> showPermissionDialog(
    BuildContext context, Function callback) async {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Photo Access Required"),
      content: const Text(
        "To upload photos or set your profile picture, we need access to your photo library. We respect your privacy and will only use this for the stated purpose.",
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            requestPhotoPermission(callback);
          },
          child: const Text("Allow Access"),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Cancel"),
        ),
      ],
    ),
  );
}

Future<void> requestStoragePermission() async {
  if (await Permission.storage.isDenied) {
    await Permission.storage.request();
  }
}

class PermissionManager {
  static Future<bool> requestCameraPermission(BuildContext context) async {
    final status = await Permission.camera.request();
    if (status.isPermanentlyDenied && context.mounted) {
      _showPermanentlyDeniedDialog(
        context,
        "Camera Permission Required",
        "We need camera access to let you take photos. Please enable it in settings.",
      );
      return false;
    }
    return status.isGranted;
  }

  static Future<bool> requestPhotosPermission(BuildContext context) async {
    final status = await Permission.photos.request();
    if (status.isPermanentlyDenied && context.mounted) {
      _showPermanentlyDeniedDialog(
        context,
        "Photos Permission Required",
        "We need photos access to let you choose images. Please enable it in settings.",
      );
      return false;
    }
    return status.isGranted;
  }

  static Future<void> _showPermanentlyDeniedDialog(
    BuildContext context,
    String title,
    String message,
  ) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => openAppSettings(),
            child: const Text("Open Settings"),
          ),
        ],
      ),
    );
  }

  /// Check and request multiple permissions at once
  static Future<bool> requestMultiplePermissions(
    BuildContext context, {
    bool camera = false,
    bool photos = false,
  }) async {
    final permissions = <Future<bool>>[];

    if (camera) {
      permissions.add(requestCameraPermission(context));
    }
    if (photos) {
      permissions.add(requestPhotosPermission(context));
    }

    final results = await Future.wait(permissions);
    return results.every((granted) => granted);
  }

  /// Check if a specific permission is granted
  static Future<bool> checkPermission(Permission permission) async {
    return await permission.isGranted;
  }
}
