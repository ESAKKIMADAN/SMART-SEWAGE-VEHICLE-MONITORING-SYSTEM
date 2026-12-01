import '../../models/alert_model.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';

/// Supported UI languages (strictly Tamil and English only).
enum AppLanguage {
  english('EN', 'English'),
  tamil('தமிழ்', 'தமிழ்');

  const AppLanguage(this.shortLabel, this.displayName);
  final String shortLabel;
  final String displayName;
}

/// Simple bilingual strings for Chengalpattu Sewage Vehicle Drivers.
class AppStrings {
  const AppStrings(this.lang);

  final AppLanguage lang;

  bool get isTamil => lang == AppLanguage.tamil;

  String t(String en, String ta) => isTamil ? ta : en;

  // Government header & branding
  String get govTitle => t(
        'Government of Tamil Nadu',
        'தமிழ்நாடு அரசு',
      );
  String get districtTitle => t(
        'Chengalpattu District • Sewage Vehicle Monitoring',
        'செங்கல்பட்டு மாவட்டம் • கழிவுநீர் வாகன கண்காணிப்பு',
      );
  String get appShortTitle => t(
        'Chengalpattu Driver Portal',
        'செங்கல்பட்டு ஓட்டுநர் செயலி',
      );

  // Language toggle
  String get switchLanguageTooltip => t(
        'Switch to Tamil',
        'ஆங்கிலத்திற்கு மாற்று',
      );

  // Login screen
  String get driverSignIn => t('Driver Sign In', 'ஓட்டுநர் உள்நுழைவு');
  String get emailLabel => t('Driver ID / Email', 'ஓட்டுநர் மின்னஞ்சல்');
  String get passwordLabel => t('Password', 'கடவுச்சொல்');
  String get signInButton => t('Sign In', 'உள்நுழைக');
  String get serverSettings => t('Server Settings', 'சர்வர் அமைப்பு');
  String get useLiveServer => t('Use Live Government Server', 'நேரடி அரசு சர்வர் பயன்படுத்து');
  String get applySettings => t('Save Settings', 'அமைப்பை சேமி');

  // Sync banner
  String get onlineStatus => t('Connected', 'இணைப்பில் உள்ளது');
  String get offlineModeStatus => t('Offline Mode', 'ஆஃப்லைன் நிலை');
  String pendingSync(int count) => isTamil
      ? 'அனுப்ப காத்திருக்கும் தரவு: $count'
      : 'Waiting to send: $count';
  String get sendNow => t('Send Now', 'இப்போது அனுப்பு');
  String get dismiss => t('Close', 'மூடு');

  // Bottom navigation tabs (5 simple labels)
  String get tabTrip => t('My Trip', 'என் பயணம்');
  String get tabMap => t('Route', 'வழி');
  String get tabGps => t('GPS', 'ஜி.பி.எஸ்');
  String get tabPhoto => t('Photo', 'புகைப்படம்');
  String get tabReport => t('Finish/Help', 'முடிவு/புகார்');

  // Vehicle & Trip page
  String get myVehicle => t('My Vehicle', 'என் வாகனம்');
  String get vehicleNumber => t('Vehicle No.', 'வாகன எண்');
  String get vehicleType => t('Vehicle Type', 'வாகன வகை');
  String get capacity => t('Tank Size', 'தொட்டி அளவு');
  String get driverName => t('Driver', 'ஓட்டுநர்');
  String get mobile => t('Mobile', 'அலைபேசி');
  String get currentTrip => t('Current Trip', 'தற்போதைய பயணம்');
  String get tripNumber => t('Trip No.', 'பயண எண்');
  String get pickupPlace => t('Pickup Place', 'சேகரிப்பு இடம்');
  String get dumpPlace => t('Dump Place', 'கழிவு மையம்');
  String get timeLabel => t('Time', 'நேரம்');
  String get notesLabel => t('Note', 'குறிப்பு');
  String get allTrips => t('Today\'s Trips', 'இன்றைய பயணங்கள்');
  String get selectTrip => t('Open', 'திற');
  String get noTrips => t('No trips assigned today.', 'இன்று பயணங்கள் இல்லை.');

  // Simple stage action buttons
  String actionLabelForNextStage(TripStatus next) {
    return switch (next) {
      TripStatus.started => t('Start Trip', 'பயணத்தைத் தொடங்கு'),
      TripStatus.collectionCompleted =>
        t('Pickup Completed', 'சேகரிப்பு முடிந்தது'),
      TripStatus.inTransit =>
        t('Going to Dump Site', 'கழிவு மையத்திற்கு செல்கிறேன்'),
      TripStatus.disposalPending =>
        t('Reached Dump Site', 'கழிவு மையம் வந்துவிட்டேன்'),
      TripStatus.completed => t('Finish Trip', 'பயணத்தை முடி'),
      _ => next.label,
    };
  }

  String tripStatusLabel(TripStatus status) {
    return switch (status) {
      TripStatus.assigned => t('Assigned', 'ஒதுக்கப்பட்டது'),
      TripStatus.started => t('Started', 'தொடங்கியது'),
      TripStatus.collectionCompleted => t('Picked Up', 'சேகரிப்பு முடிந்தது'),
      TripStatus.inTransit => t('On the Way', 'வழியில் உள்ளது'),
      TripStatus.disposalPending =>
        t('Waiting for Photo / Dump', 'கழிவு மையத்தில் உள்ளது'),
      TripStatus.completed => t('Completed', 'முடிந்தது'),
      TripStatus.cancelled => t('Cancelled', 'ரத்து செய்யப்பட்டது'),
    };
  }

  String vehicleStatusLabel(VehicleStatus status) {
    return switch (status) {
      VehicleStatus.available => t('Ready', 'தயார்'),
      VehicleStatus.assigned => t('Assigned', 'ஒதுக்கப்பட்டது'),
      VehicleStatus.onTrip => t('On Trip', 'பயணத்தில்'),
      VehicleStatus.maintenance => t('Repair', 'பழுதுபார்ப்பு'),
      VehicleStatus.inactive => t('Inactive', 'செயலில் இல்லை'),
    };
  }

  // Navigation page
  String get myLocation => t('My Location', 'என் இருப்பிடம்');
  String get updateGps => t('Update GPS', 'இருப்பிடம் புதுப்பி');
  String get openGoogleMaps => t('Open Google Maps', 'கூகுள் மேப் திற');
  String get distance => t('Distance', 'தூரம்');
  String get insideDumpArea =>
      t('Inside Dump Area', 'கழிவு மையத்திற்குள் உள்ளது');
  String get outsideDumpArea =>
      t('Outside Dump Area', 'கழிவு மையத்திற்கு வெளியே');
  String get siteContact => t('Plant Contact', 'மையத் தொடர்பு');

  // GPS page
  String get gpsTracking => t('Live GPS Tracking', 'நேரடி ஜி.பி.எஸ்');
  String get startGps => t('Turn On GPS', 'ஜி.பி.எஸ் இயக்கு');
  String get stopGps => t('Turn Off GPS', 'ஜி.பி.எஸ் நிறுத்து');
  String get gpsOn => t('GPS On', 'இயக்கத்தில்');
  String get gpsOff => t('GPS Off', 'நிறுத்தப்பட்டது');
  String get speed => t('Speed', 'வேகம்');
  String get stoppedTime => t('Stopped Time', 'நின்ற நேரம்');
  String get stoppageAlertBox => t(
        'Vehicle stopped for too long. Report sent to office.',
        'வாகனம் நீண்ட நேரம் நின்றுள்ளது. அலுவலகத்திற்கு தகவல் அனுப்பப்பட்டது.',
      );
  String get demoGpsTools => t(
        'Testing Options (Demo Only)',
        'சோதனை விருப்பங்கள் (டெமோ மட்டும்)',
      );

  // Photo page
  String get disposalPhotoTitle =>
      t('Disposal Proof Photo', 'கழிவு இறக்கிய புகைப்படம்');
  String get takePhoto => t('Take Photo', 'கேமராவில் எடு');
  String get pickFromPhone => t('From Phone', 'போனிலிருந்து எடு');
  String get uploadPhoto => t('Send Photo', 'புகைப்படம் அனுப்பு');
  String get photoUploaded => t('Photo Saved', 'புகைப்படம் சேமிக்கப்பட்டது');
  String get noPhotoYet =>
      t('No photo sent yet.', 'இன்னும் புகைப்படம் அனுப்பவில்லை.');
  String get allowOutsideCheckbox => t(
        'Send even if outside dump area (Office will be notified)',
        'மையத்திற்கு வெளியே இருந்தாலும் அனுப்பு (அலுவலகத்திற்கு தகவல் செல்லும்)',
      );

  // Completion & Report page
  String get tripSteps => t('Trip Steps', 'பயண நிலைகள்');
  String get reportProblemTitle => t('Report a Problem', 'பிரச்சனை புகார் செய்');
  String get problemType => t('Problem Type', 'பிரச்சனை வகை');
  String get urgency => t('Urgency', 'அவசர நிலை');
  String get writeDetails =>
      t('Write short details (e.g. tyre puncture, road block)',
          'சுருக்கமாக எழுதவும் (எ.கா. டயர் பஞ்சர், சாலை அடைப்பு)');
  String get sendReport => t('Send to Office', 'அலுவலகத்திற்கு அனுப்பு');
  String get sentReports => t('Sent Reports', 'அனுப்பிய புகார்கள்');

  String alertTypeLabel(AlertType type) {
    return switch (type) {
      AlertType.unexpectedStoppage =>
        t('Vehicle Stopped / Breakdown', 'வாகனம் நின்றது / பழுது'),
      AlertType.unauthorisedDisposal =>
        t('Wrong Dump Location', 'தவறான கழிவு இடம்'),
      AlertType.tripDelay => t('Trip Delay / Traffic', 'பயண தாமதம் / போக்குவரத்து'),
      AlertType.missingDisposalPhoto =>
        t('Camera / Photo Issue', 'புகைப்படம் எடுக்க முடியவில்லை'),
      AlertType.gpsSignalLoss => t('GPS Signal Problem', 'ஜி.பி.எஸ் சிக்னல் இல்லை'),
      AlertType.maintenanceReminder =>
        t('Vehicle Repair Needed', 'வாகன பழுது தேவை'),
      AlertType.unusualDeviation =>
        t('Road Blocked / Route Changed', 'சாலை அடைப்பு / வழி மாற்றம்'),
    };
  }

  String severityLabel(AlertSeverity severity) {
    return switch (severity) {
      AlertSeverity.critical => t('Urgent', 'மிக அவசரம்'),
      AlertSeverity.warning => t('Medium', 'நடுத்தரம்'),
      AlertSeverity.information => t('Normal', 'சாதாரணம்'),
    };
  }
}
