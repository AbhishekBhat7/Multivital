class AppStrings {
  AppStrings._();

  // App
  static const String appName = "MultiVital Monitor";
  static const String splashTagline = "Your Health, Real-Time";

  // Status
  static const String disconnected = "Disconnected";
  static const String scanning = "Scanning...";
  static const String connecting = "Connecting...";
  static const String deviceNotFound = "Device not found";
  static String connected(String name) => "Connected: $name";

  // Sections
  static const String liveSignalTitle = "ECG Wave Form";
  static const String vitalsTitle = "Vital (every 30s)";
  static const String extrasTitle = "ECG Parameters (every 30s)";
  static const String waitingForData = "Waiting for data...";

  // Controls
  static const String play = "Play";
  static const String pause = "Pause";
  static const String resume = "Resume";
  static const String record = "Record";
  static const String recording = "Recording";
  static const String stopRecording = "Stop & Save";
  static const String sessionSaved = "Session recorded and saved successfully!";

  // Sessions Tab
  static const String sessionsTitle = "Recorded Sessions";
  static const String noSessions = "No Recorded Sessions";
  static const String noSessionsSubtitle =
      "Record a live monitoring session to review ECG waveforms and vitals history here.";
  static const String sessionDetailTitle = "Session Details";
  static const String recordedEcgTitle = "Recorded ECG Waveform";
  static const String recordedVitalsTitle = "Vitals & ECG Parameters History";
  static const String deleteSessionConfirm = "Delete this recorded session?";

  // Vitals
  static const List<String> vitalLabels = [
    "HR", "SpO2", "RR", "Body Temp", "HRV", "BP"
  ];
  static const List<String> vitalUnits = [
    "bpm", "%", "brpm", "°C", "ms", "mmHg"
  ];

  // Extras
  static const List<String> extraLabels = [
    "PR_ms", "QRS_ms", "Q_ms", "QT_ms", "QTc_ms"
  ];

  // Profile
  static const String profileTitle = "Profile";
  static const String editProfile = "Edit Profile";
  static const String saveProfile = "Save Profile";
  static const String profileSaved = "Profile saved successfully!";
  static const String name = "Name";
  static const String gender = "Gender";
  static const String email = "Email";
  static const String phone = "Phone Number";
  static const String age = "Age";
  static const String location = "Location";

  // Gender options
  static const List<String> genderOptions = ["Male", "Female", "Other"];

  // Placeholder
  static const String defaultValue = "--";

  // Device names to scan
  static const List<String> deviceNames = ["ESP32S3", "ULTIVITAL"];
}

