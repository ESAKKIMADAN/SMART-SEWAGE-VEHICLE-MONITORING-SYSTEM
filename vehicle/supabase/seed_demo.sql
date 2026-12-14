-- Optional Chengalpattu District starter seed data across Driver, Admin & Super Admin.
-- Run after schema.sql and super_admin_policies.sql.

insert into public.panchayats (id, name, district, code, status, contact_name, contact_phone, contact_email)
values
  ('chengalpattu-panchayat-01', 'Chengalpattu / Maraimalai Nagar Panchayat', 'Chengalpattu District, Tamil Nadu', 'CGL-MMN-001', 'active', 'Santhosh Kumar', '+91 94430 11204', 'admin@chengalpattu.gov.in'),
  ('p-gdp', 'Guduvancheri Panchayat', 'Chengalpattu District, Tamil Nadu', 'CGL-GDP-002', 'active', 'R. Meena', '+91 98400 22110', 'admin@guduvancheri.gov.in')
on conflict (id) do nothing;

insert into public.owners (id, panchayat_id, name, mobile_number, email, address, registration_details, is_active)
values
  ('own-01', 'chengalpattu-panchayat-01', 'K. Murugan (Chengalpattu Fleet)', '+91 98400 77889', 'chengalpattu.fleet@gmail.com', 'G.S.T. Road, Chengalpattu', 'TN-CGL-REG-2025-101', true)
on conflict (id) do nothing;

insert into public.vehicles (id, panchayat_id, registration_number, vehicle_type, capacity_litres, owner_id, owner_name, owner_phone, owner_email, assigned_driver_id, assigned_driver_name, insurance_expiry, fitness_expiry, status, last_known_lat, last_known_lng, last_location_update)
values
  ('veh-01', 'chengalpattu-panchayat-01', 'TN-19-SV-1042', 'Vacuum Suction Tanker', 6000, 'own-01', 'K. Murugan (Chengalpattu Fleet)', '+91 98400 77889', 'chengalpattu.fleet@gmail.com', 'drv-01', 'Madan Kumar', now() + interval '95 days', now() + interval '40 days', 'assigned', 12.6995, 79.9685, now())
on conflict (id) do nothing;

insert into public.drivers (id, panchayat_id, name, mobile_number, email, licence_number, licence_expiry, login_pin, assigned_vehicle_id, assigned_vehicle_number, employment_status)
values
  ('drv-01', 'chengalpattu-panchayat-01', 'Madan Kumar', '+91 98400 11223', 'madan.driver@chengalpattu.gov.in', 'TN19-2019004512', now() + interval '420 days', '1234', 'veh-01', 'TN-19-SV-1042', 'active')
on conflict (id) do nothing;

insert into public.disposal_locations (id, panchayat_id, name, address, latitude, longitude, geofence_radius_meters, contact_person, contact_number, is_operational, instructions)
values
  ('disp-01', 'chengalpattu-panchayat-01', 'Chengalpattu FSTP & STP Plant', 'G.S.T. Road Treatment Zone, Chengalpattu', 12.6819, 79.9888, 200, 'S. Arumugam', '+91 94431 11220', true, 'Enter through Gate 2 and scan vehicle inside the plant area.'),
  ('disp-02', 'chengalpattu-panchayat-01', 'Maraimalai Nagar STP Station', 'Industrial Estate Service Road, Maraimalai Nagar', 12.7745, 80.0180, 150, 'K. Muthu', '+91 94432 88990', true, 'Wait for plant operator sign-off before opening discharge valve.')
on conflict (id) do nothing;

insert into public.trips (id, panchayat_id, trip_code, vehicle_id, vehicle_number, driver_id, driver_name, collection_location, collection_lat, collection_lng, collection_geofence_meters, disposal_location_id, disposal_location_name, scheduled_at, status, instructions, progress_percent)
values
  ('trip-01', 'chengalpattu-panchayat-01', 'TRP-CGL-101', 'veh-01', 'TN-19-SV-1042', 'drv-01', 'Madan Kumar', 'Ward 4 Old Bus Stand Septic Tank, Chengalpattu', 12.6921, 79.9760, 150, 'disp-01', 'Chengalpattu FSTP & STP Plant', now() + interval '15 minutes', 'assigned', 'Empty septic tank (~5,000 L) and take directly to Chengalpattu plant.', 0)
on conflict (id) do nothing;
