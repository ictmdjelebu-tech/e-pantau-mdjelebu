// Error Helper - Formats error messages for better user experience

class ErrorHelper {
  static String formatErrorMessage(String error) {
    // Messages from the e-PANTAU server are already written for users.
    final message = error.replaceFirst(RegExp(r'^Exception:\s*'), '');
    final lowerError = message.toLowerCase();

    if (lowerError.contains('socketexception') || lowerError.contains('failed host lookup') || lowerError.contains('clientexception')) {
      return 'Tiada sambungan internet. Sila semak sambungan anda dan cuba lagi.';
    }
    if (lowerError.contains('timeout')) {
      return 'Permintaan mengambil masa terlalu lama. Sila cuba lagi.';
    }
    if (lowerError.contains('location permission denied') || lowerError.contains('location services are disabled')) {
      return 'Akses lokasi ditolak. Sila hidupkan GPS dan benarkan akses lokasi dalam tetapan telefon.';
    }
    if (lowerError.contains('failed to get location')) {
      return 'Lokasi GPS tidak dapat dikesan. Sila pastikan GPS dihidupkan dan cuba lagi di kawasan terbuka.';
    }
    return message;
  }
}
