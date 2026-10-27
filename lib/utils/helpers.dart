class Helpers {
  Helpers._();

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  static String formatTime(DateTime t) {
    return "${t.hour.toString().padLeft(2, '0')}"
        ":${t.minute.toString().padLeft(2, '0')}"
        ":${t.second.toString().padLeft(2, '0')}";
  }

  static String formatDate(DateTime t) {
    final month = _months[t.month - 1];
    return "${t.day} $month ${t.year}";
  }

  static String formatDateTime(DateTime t) {
    return "${formatDate(t)}, ${formatTime(t)}";
  }

  static String formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  static String decodeBleValue(List<int> value) {
    return String.fromCharCodes(
      value.where((b) => b >= 32 && b < 127),
    ).trim();
  }

  static bool isValidEmail(String email) {
    if (email.isEmpty) return true; // optional
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  static bool isValidPhone(String phone) {
    if (phone.isEmpty) return true; // optional
    return RegExp(r'^\+?[\d\s-]{7,15}$').hasMatch(phone);
  }
}
