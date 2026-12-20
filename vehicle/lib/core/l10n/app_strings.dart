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
        'Chengalpattu Driver App',
        'செங்கல்பட்டு ஓட்டுநர் செயலி',
      );

  // Login with Number Plate Scan + PIN
  String get driverSignIn => t('Driver Login', 'ஓட்டுநர் உள்நுழைவு');
  String get scanNumberPlate =>
      t('Scan Number Plate', 'நம்பர் பிளேட் ஸ்கேன்');
  String get plateNumberLabel =>
      t('Vehicle Number (Username)', 'வாகன எண் (பயனர் பெயர்)');
  String get pinLabel => t('Login PIN (Password)', 'உள்நுழைவு பின் (PIN)');
  String get signInButton => t('Login', 'உள்நுழைக');
  String get plateScanned =>
      t('Number plate detected', 'நம்பர் பிளேட் கண்டறியப்பட்டது');
  String get serverSettings => t('Server Settings', 'சர்வர் அமைப்பு');
  String get useLiveServer =>
      t('Use Live Government Server', 'நேரடி அரசு சர்வர் பயன்படுத்து');
  String get applySettings => t('Save Settings', 'அமைப்பை சேமி');

  // Sync banner
  String pendingSync(int count) => isTamil
      ? 'அனுப்ப காத்திருக்கும் தரவு: $count'
      : 'Waiting to send: $count';
  String get sendNow => t('Send Now', 'இப்போது அனுப்பு');
  String get dismiss => t('Close', 'மூடு');

  // 4 Simple Bottom Tabs
  String get tabWorks => t('Works', 'பணிகள்');
  String get tabMap => t('Map', 'வரைபடம்');
  String get tabLogs => t('Old Logs', 'பழைய பதிவுகள்');
  String get tabAccount => t('Account', 'கணக்கு');

  // Page 1: Scheduled Works
  String get scheduledWorks => t('Scheduled Works', 'திட்டமிட்ட பணிகள்');
  String get startButton => t('Start', 'தொடங்கு');
  String get continueButton => t('Open Map', 'வரைபடம் திற');
  String get customerPlace => t('Customer Place', 'வாடிக்கையாளர் இடம்');
  String get releasePlace => t('Release Place', 'கழிவு இறக்கும் இடம்');
  String get scheduledTime => t('Time', 'நேரம்');
  String get noWorks => t('No scheduled works.', 'பணிகள் எதுவும் இல்லை.');

  // Page 2: Map & Guided Workflow
  String get routeMap => t('Route Map', 'வழி வரைபடம்');
  String get openGoogleMaps => t('Google Maps', 'கூகுள் மேப்');
  String get currentLocation => t('Current Location', 'தற்போதைய இடம்');
  String get updateLocation => t('Update My GPS', 'இருப்பிடம் புதுப்பி');
  String get liveGpsLabel => t('Live GPS', 'நேரடி ஜி.பி.எஸ்');
  String get demoGpsLabel => t('Demo GPS', 'டெமோ ஜி.பி.எஸ்');
  String get startedFrom => t('Started At', 'தொடங்கிய இடம்');
  String get workDoneButton => t('Dropped / Work Done', 'எடுத்தாச்சு / வேலை முடிந்தது');
  String get reachClientFirst => t(
        'Reach client house coordinates to unlock',
        'வாடிக்கையாளர் இடத்தை அடைந்த பின்பே அழுத்த முடியும்',
      );
  String get reachDisposalFirst => t(
        'Reach allocated release place to unlock',
        'ஒதுக்கிய கழிவு இடத்தை அடைந்த பின்பே அழுத்த முடியும்',
      );
  String get atClientPlace =>
      t('At Client House', 'வாடிக்கையாளர் இடத்தில் உள்ளது');
  String get notAtClientPlace =>
      t('Heading to Client', 'வாடிக்கையாளர் இடத்திற்கு செல்கிறது');
  String get reachedPlaceButton =>
      t('Reached Release Place', 'இறக்கும் இடம் வந்தது');
  String get takePictureButton =>
      t('Scan Vehicle & Plate', 'வாகனம் & நம்பர் பிளேட் ஸ்கேன்');
  String get verifyAndUpload =>
      t('Live Scanner Active', 'நேரடி ஸ்கேனர் செயல்பாட்டில்');
  String get scannerTitle =>
      t('Live Vehicle & Plate Scanner', 'நேரடி வாகனம் & பிளேட் ஸ்கேனர்');
  String get scannerSubtitle => t(
        'Point rear camera at the vehicle & number plate. Auto-advances when matched (no uploads).',
        'பின்புற கேமராவை வாகனம் மற்றும் நம்பர் பிளேட்டை நோக்கிப் பிடிக்கவும். பொருந்தியதும் தானாக அடுத்த நிலைக்கு செல்லும்.',
      );
  String get antiSpoofActive => t(
        'Anti-Spoof Active: Mobile screens & paper photos blocked',
        'போலி தடுப்பு: மொபைல் திரை & காகித புகைப்படம் அனுமதிக்கப்படாது',
      );
  String get finishButton => t('Finish', 'முடி');
  String get distance => t('Distance', 'தூரம்');
  String get insidePlace =>
      t('Inside Assigned Place', 'அனுமதி இடத்திற்குள் உள்ளது');
  String get outsidePlace =>
      t('Outside Assigned Place', 'அனுமதி இடத்திற்கு வெளியே');
  String get mlCheckTitle => t('ML Verification', 'ML சரிபார்ப்பு');
  String get mlVehicleOk =>
      t('Sewage vehicle recognized', 'கழிவுநீர் வாகனம் உறுதி செய்யப்பட்டது');
  String get mlVehicleFail =>
      t('Sewage vehicle not recognized', 'கழிவுநீர் வாகனம் தெரியவில்லை');
  String get mlLocationOk =>
      t('Vehicle is at assigned place', 'வாகனம் சரியான இடத்தில் உள்ளது');
  String get mlLocationFail =>
      t('Move vehicle inside assigned release place',
          'வாகனத்தை அனுமதி இடத்திற்குள் கொண்டு செல்லவும்');
  String get reportProblemButton => t('Report Problem', 'பிரச்சனை புகார்');
  String get noActiveTripOnMap => t(
        'Go to Works tab and press Start on a trip.',
        'பணிகள் பக்கத்தில் சென்று தொடங்கவும்.',
      );

  // Page 3: Old Logs
  String get oldLogsTitle => t('Old Trip Logs', 'பழைய பயண பதிவுகள்');
  String get noOldLogs =>
      t('No completed trips yet.', 'முடிந்த பயணங்கள் இல்லை.');
  String get verifiedBadge => t('ML Verified', 'ML உறுதி');
  String get completedAt => t('Finished', 'முடிந்த நேரம்');

  // Page 4: Account Details
  String get vehicleDetails => t('Vehicle Details', 'வாகன விவரம்');
  String get ownerDetails => t('Owner Details', 'உரிமையாளர் விவரம்');
  String get driverDetails => t('Current Driver', 'தற்போதைய ஓட்டுநர்');
  String get vehicleNumber => t('Vehicle No.', 'வாகன எண்');
  String get vehicleType => t('Type', 'வகை');
  String get capacity => t('Capacity', 'கொள்ளளவு');
  String get ownerName => t('Owner Name', 'உரிமையாளர் பெயர்');
  String get ownerPhone => t('Owner Phone', 'உரிமையாளர் எண்');
  String get ownerGmail => t('Owner Gmail', 'உரிமையாளர் ஜிமெயில்');
  String get driverName => t('Driver Name', 'ஓட்டுநர் பெயர்');
  String get driverPhone => t('Driver No.', 'ஓட்டுநர் எண்');
  String get driverGmail => t('Driver Email', 'ஓட்டுநர் மின்னஞ்சல்');
  String get licenceNo => t('Licence No.', 'உரிமம் எண்');
  String get logout => t('Logout', 'வெளியேறு');

  // Problem / Stoppage reporting
  String get reportProblemTitle => t('Report Problem', 'பிரச்சனை புகார் செய்');
  String get problemType => t('Problem Type', 'பிரச்சனை வகை');
  String get urgency => t('Urgency', 'அவசர நிலை');
  String get writeDetails => t('Details', 'விவரம்');
  String get sendReport => t('Send Report', 'புகார் அனுப்பு');

  String tripStatusLabel(TripStatus status) {
    return switch (status) {
      TripStatus.journeyStarted => t('Journey Started', 'பயணம் தொடங்கியது'),
      TripStatus.atPickup => t('At Pickup', 'வாடிக்கையாளர் இடத்தில்'),
      TripStatus.loading => t('Loading', 'ஏற்றப்படுகிறது'),
      TripStatus.pickupCompleted => t('Pickup Completed', 'ஏற்றுதல் முடிந்தது'),
      TripStatus.enRouteToFstp => t('Going to FSTP', 'FSTP-க்கு செல்கிறது'),
      TripStatus.atFstp => t('At FSTP Gate', 'FSTP வாயிலில்'),
      TripStatus.paymentPending => t('Payment Pending', 'கட்டணம் நிலுவை'),
      TripStatus.paymentSuccess => t('Payment Paid', 'கட்டணம் செலுத்தப்பட்டது'),
      TripStatus.paymentFailed => t('Payment Failed', 'கட்டணம் தோல்வி'),
      TripStatus.completed => t('Completed', 'முடிந்தது'),
    };
  }

  String vehicleStatusLabel(VehicleStatus status) {
    return switch (status) {
      VehicleStatus.available => t('Ready', 'தயார்'),
      VehicleStatus.assigned => t('Assigned', 'ஒதுக்கப்பட்டது'),
      VehicleStatus.onTrip => t('On Trip', 'பயணத்தில்'),
      VehicleStatus.maintenance => t('Repair', 'பழுது'),
      VehicleStatus.inactive => t('Inactive', 'செயலில் இல்லை'),
    };
  }

  String alertTypeLabel(AlertType type) {
    return switch (type) {
      AlertType.unexpectedStoppage =>
        t('Vehicle Stopped / Breakdown', 'வாகனம் நின்றது / பழுது'),
      AlertType.unauthorisedDisposal =>
        t('Wrong Dump Location', 'தவறான கழிவு இடம்'),
      AlertType.tripDelay =>
        t('Trip Delay / Traffic', 'பயண தாமதம் / போக்குவரத்து'),
      AlertType.missingDisposalPhoto =>
        t('Camera / Photo Issue', 'புகைப்படம் எடுக்க முடியவில்லை'),
      AlertType.gpsSignalLoss =>
        t('GPS Signal Problem', 'ஜி.பி.எஸ் சிக்னல் இல்லை'),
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
