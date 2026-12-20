# SSVMS - FSTP Security app (Developer 3)

Flutter/Dart app for the security guard at the FSTP gate: scan number plate -> check vehicle -> save arrival (photo, quantity) -> payment QR for the **Admin-set amount** -> payment result -> visit completed and the **driver's trip is closed**.

Only the `fstp/` folder is touched. Admin, Driver, web_gate and shared code are not modified.

## Run the demo (PWA on localhost)
Double-click `run_fstp_demo.bat`, or:

    flutter create . --platforms=web,android --project-name ssvms_fstp   # first time only
    flutter pub get
    flutter run -d chrome --web-port 8080

Open http://localhost:8080. On a laptop the app shows inside a phone frame.
Demo login: `FSTP-MMN-001` / `Test@1234` (tap a chip on the login screen). `FSTP-MMN-005` is deactivated on purpose.

Without Supabase keys the app runs in **DEMO mode** (local test data, clearly labelled). Account > "Demo console" simulates the Admin (set amount, ledger) and the Driver app (trip closes).

## Live (Supabase)
1. Run `supabase/fstp_setup.sql` after `shared/supabase/unified_setup.sql`.
2. Run with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` (public key only).
3. Live build without test buttons: add `--dart-define=FSTP_TEST_MODE=false` (needs `RealPaymentGateway`).

## Payments
* Amount = `disposal_locations.tariff_amount_paise`, set by Admin (RPC `set_fstp_tariff`). The guard cannot edit it. Test mode falls back to Rs 300 only when Admin has not set one; a live build blocks payment instead.
* All payment code is behind `PaymentGateway`. `MockPaymentGateway` now (QR scheme `ssvms-test://pay?...`, Success/Failed/Pending test buttons). Swap in `RealPaymentGateway` later: backend creates the order and verifies with the provider. No gateway secret in the app; UPI PINs are never handled.
* Payment is only accepted when the gateway reports PAID.

## Integration contract
* QR payload: `ssvms-test://pay?order=<id>&visit=<id>&fstp=<id>&amt=<paise>&cur=INR&test=1`
* Driver app: on QR scan show `amt` (paise) as a fixed amount. FSTP sets `trips.status='completed'` after payment, so the driver's trip closes.
* Admin: reads `payments` (visit_id, order_id, is_test, paid_at), `fstp_visits`, `fstp_visit_logs`.
* Theme: Driver green/black + Admin status colours/navy. Change in `lib/core/theme/fstp_theme.dart` only.
