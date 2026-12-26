/// Reasons a sign-in step can fail, with the message shown to the user.
enum AuthFailure implements Exception {
  offline('No hay conexión. Revisa tu internet e intenta de nuevo.'),
  invalidEmail('Ese correo no es válido. Revísalo.'),
  invalidCode('El código no es correcto o ya venció. Pide uno nuevo.'),
  tooManyRequests('Pediste varios códigos seguidos. Espera un minuto.'),
  notAllowed('Este correo no tiene acceso a la app.'),
  canceled('Cancelaste el inicio de sesión.'),
  unknown('No pudimos iniciar sesión. Intenta de nuevo.');

  const AuthFailure(this.message);

  final String message;
}
