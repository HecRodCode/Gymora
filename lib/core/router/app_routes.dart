abstract final class AppRoutes {
  static const signIn = '/sign-in';
  static const verifyCode = '/sign-in/code';
  static const today = '/today';
  static const calendar = '/calendar';
  static const progress = '/progress';
  static const exercises = '/exercises';
  static const exercise = ':id';

  static String verifyCodeFor(String email) =>
      Uri(path: verifyCode, queryParameters: {'email': email}).toString();

  static String exerciseFor(String id) =>
      '$exercises/${Uri.encodeComponent(id)}';
}
