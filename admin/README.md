# Maraimalai Nagar Panchayat Admin Portal

Flutter/Dart admin portal for the Chengalpattu Smart Sewage Vehicle Monitoring System pilot at Maraimalai Nagar.

## Admin features

- Dashboard KPIs, view-only trip history, simulated vehicle monitoring and stale-GPS alerts.
- Vehicle registration with required owner/driver contacts, parking address, unique vehicle-number login ID, and login reset/deactivation controls.
- FSTP/disposal-site registration with address, coordinates, security contact and login controls.
- Read-only payment details with date, vehicle, FSTP and status filters, totals, and Excel-compatible CSV download.
- Date/vehicle/FSTP-filtered trip and payment reports, alerts and CSV download.
- Trip assignment and disposal-verification actions are not exposed in admin navigation.

## Demo and integration limits

The portal currently uses in-memory sample data. Changes disappear when the app restarts. GPS positions, trip photos and payment records are illustrative; no live database, backend, map provider or authentication service is connected. Account screens store login IDs and reset/deactivation state only: they never store or display passwords. Secure temporary-password delivery, first-login password changes, per-FSTP access isolation and persistent shared records must be implemented by the authentication/backend integration before production use.

## Run locally

```powershell
flutter pub get
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 8080
```

Open `http://127.0.0.1:8080/`.

## Geofence demo

Disposal-site coordinates, service zones, and vehicle positions are illustrative—not live GPS data or official Panchayat boundaries. Confirm facility authorisation, coordinates, and permitted radii with the local authority before operational use. Loaded-vehicle stoppage alerts remain disabled pending Collector Office confirmation.
