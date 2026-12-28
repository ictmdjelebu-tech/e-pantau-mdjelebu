// Password rules shared by every password field. The server applies the same rules
// (apps_script/Auth.gs validatePassword_) and also rejects common passwords.

const int passwordMinLength = 8;

const String passwordHint = 'Sekurang-kurangnya $passwordMinLength aksara, mengandungi huruf dan nombor';

/// Returns a Malay error message, or null when the password is acceptable.
String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.length < passwordMinLength) return 'Sekurang-kurangnya $passwordMinLength aksara';
  if (v.length > 128) return 'Maksimum 128 aksara';
  if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'[0-9]').hasMatch(v)) {
    return 'Mesti mengandungi huruf dan nombor';
  }
  return null;
}
