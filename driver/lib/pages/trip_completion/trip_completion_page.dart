import 'package:flutter/material.dart';

import '../../core/utils/trip_state_machine.dart';
import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 5a: Simple step-by-step trip checklist & completion.
class TripCompletionPage extends StatefulWidget {
  const TripCompletionPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<TripCompletionPage> createState() => _TripCompletionPageState();
}

class _TripCompletionPageState extends State<TripCompletionPage> {
  final _overrideController = TextEditingController();
  bool _allowNoPhotoOverride = false;

  @override
  void dispose() {
    _overrideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;
    final trip = store.activeTrip;

    if (trip == null) {
      return Center(child: Text(s.noTrips));
    }

    final stages = [
      TripStatus.assigned,
      TripStatus.started,
      TripStatus.collectionCompleted,
      TripStatus.inTransit,
      TripStatus.disposalPending,
      TripStatus.completed,
    ];
    final currentIndex = stages.indexOf(trip.status);
    final nextStage = TripStateMachine.nextStageFor(trip.status);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: '${s.tripSteps} (${trip.tripCode})',
          trailing: StatusChip(
            label: s.tripStatusLabel(trip.status),
            color: trip.status == TripStatus.completed
                ? Colors.green
                : Colors.teal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...List.generate(stages.length, (i) {
                final stage = stages[i];
                final done = currentIndex >= i;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    done ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: done ? Colors.green : Colors.grey,
                  ),
                  title: Text(
                    s.tripStatusLabel(stage),
                    style: TextStyle(
                      fontWeight: currentIndex == i
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              }),
              const Divider(height: 18),
              KeyValueRow(
                label: s.tabPhoto,
                value: trip.hasDisposalPhoto ? s.photoUploaded : s.noPhotoYet,
                valueColor: trip.hasDisposalPhoto ? Colors.green : Colors.red,
              ),
              const SizedBox(height: 10),
              if (nextStage == TripStatus.completed &&
                  !trip.hasDisposalPhoto) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _allowNoPhotoOverride,
                  onChanged: (v) =>
                      setState(() => _allowNoPhotoOverride = v ?? false),
                  title: Text(
                    s.t(
                      'Finish without photo (Emergency)',
                      'புகைப்படம் இல்லாமல் முடி (அவசரம்)',
                    ),
                  ),
                ),
                if (_allowNoPhotoOverride) ...[
                  TextField(
                    controller: _overrideController,
                    decoration: InputDecoration(
                      labelText: s.t('Write reason', 'காரணம் எழுதவும்'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              if (nextStage != null)
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: store.isBusy
                        ? null
                        : () => store.transitionTrip(
                              trip,
                              nextStage,
                              allowCompletionWithoutPhotoOverride:
                                  _allowNoPhotoOverride,
                              overrideReason: _overrideController.text,
                            ),
                    icon: Icon(
                      nextStage == TripStatus.completed
                          ? Icons.task_alt
                          : Icons.arrow_forward,
                    ),
                    label: Text(s.actionLabelForNextStage(nextStage)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
