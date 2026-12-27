/// A notification that the phone shows by itself at some moment. Touching it
/// opens [location].
typedef PhoneNotification = ({
  int id,
  DateTime at,
  String title,
  String body,
  String location,

  /// Asset path of the image at its side.
  String? picture,
});

/// The notifications of this phone.
abstract interface class PhoneNotifications {
  /// The location of each one that is touched, also when it opens the app.
  Stream<String> get opened;

  Future<bool> areAllowed();

  /// Asks for the permission. Android does not ask again after some rejections
  /// and it answers false.
  Future<bool> requestPermission();

  /// The page of the settings where they are allowed.
  Future<void> openSettings();

  /// Schedules only these. The ones that are on the screen and are not in the
  /// list go away.
  Future<void> replaceAll(List<PhoneNotification> notifications);
}
