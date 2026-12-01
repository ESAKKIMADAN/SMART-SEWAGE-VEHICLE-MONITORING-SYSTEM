import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/geo_utils.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 4: Simple disposal photo capture & GPS/timestamp upload.
class DisposalPhotoPage extends StatefulWidget {
  const DisposalPhotoPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<DisposalPhotoPage> createState() => _DisposalPhotoPageState();
}

class _DisposalPhotoPageState extends State<DisposalPhotoPage> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  bool _allowOutsideGeofence = false;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _selectedBytes = bytes;
        _selectedFileName = file.name;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  void _attachDemoPhoto() {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _selectedBytes = Uint8List.fromList(utf8.encode('DISPOSAL-$stamp'));
      _selectedFileName = 'disposal_$stamp.jpg';
    });
  }

  Future<void> _upload() async {
    final trip = widget.store.activeTrip;
    if (trip == null || _selectedBytes == null || _selectedFileName == null) {
      return;
    }
    final ok = await widget.store.uploadDisposalPhoto(
      trip: trip,
      imageBytes: _selectedBytes!,
      fileName: _selectedFileName!,
      allowOutsideGeofence: _allowOutsideGeofence,
    );
    if (ok && mounted) {
      setState(() {
        _selectedBytes = null;
        _selectedFileName = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;
    final trip = store.activeTrip;
    final gps = store.currentGps;
    final geofence = store.activeDisposalGeofence;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (trip == null)
          SectionCard(title: s.disposalPhotoTitle, child: Text(s.noTrips))
        else ...[
          SectionCard(
            title: s.disposalPhotoTitle,
            trailing: geofence == null
                ? null
                : StatusChip(
                    label: geofence.isInside
                        ? s.insideDumpArea
                        : s.outsideDumpArea,
                    color: geofence.isInside ? Colors.green : Colors.red,
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(label: s.tripNumber, value: trip.tripCode),
                KeyValueRow(
                  label: s.dumpPlace,
                  value: trip.disposalLocationName,
                ),
                if (geofence != null)
                  KeyValueRow(
                    label: s.distance,
                    value: GeoUtils.formatDistance(geofence.distanceMeters),
                    valueColor: geofence.isInside ? Colors.green : Colors.red,
                  ),
                KeyValueRow(
                  label: 'GPS',
                  value: gps == null
                      ? s.gpsOff
                      : '${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)}',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: Text(s.takePhoto),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: Text(s.pickFromPhone),
                    ),
                    if (!store.repository.isRemote)
                      TextButton(
                        onPressed: _attachDemoPhoto,
                        child: const Text('Demo Photo'),
                      ),
                  ],
                ),
                if (_selectedBytes != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '$_selectedFileName (${(_selectedBytes!.length / 1024).toStringAsFixed(1)} KB)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
                if (geofence != null && !geofence.isInside)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _allowOutsideGeofence,
                    onChanged: (v) =>
                        setState(() => _allowOutsideGeofence = v ?? false),
                    title: Text(s.allowOutsideCheckbox),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: (store.isBusy || _selectedBytes == null)
                        ? null
                        : _upload,
                    icon: const Icon(Icons.cloud_upload),
                    label: Text(s.uploadPhoto),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            title: s.photoUploaded,
            child: !trip.hasDisposalPhoto
                ? Text(s.noPhotoYet)
                : Column(
                    children: [
                      KeyValueRow(
                        label: s.tabPhoto,
                        value: trip.samplePhotoTitle ?? '-',
                      ),
                      KeyValueRow(
                        label: s.timeLabel,
                        value: formatDateTime(trip.photoTimestamp),
                      ),
                      KeyValueRow(
                        label: 'GPS',
                        value: trip.photoLat != null && trip.photoLng != null
                            ? '${trip.photoLat!.toStringAsFixed(5)}, ${trip.photoLng!.toStringAsFixed(5)}'
                            : '-',
                      ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}
