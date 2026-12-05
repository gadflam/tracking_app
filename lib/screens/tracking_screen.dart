import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.uid});
  final String uid;
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  String? _selected;
  String _q = '';
  late final Stream<List<Shipment>> _shipments = DataService.myShipments(widget.uid);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: StreamBuilder<List<Shipment>>(
            stream: _shipments,
            builder: (context, snap) {
              final list = snap.data ?? [];
              final cur = list.isEmpty
                  ? null
                  : list.firstWhere((s) => s.id == _selected, orElse: () => list.first);
              final shown = list
                  .where((s) => s.id.toLowerCase().contains(_q.trim().toLowerCase()))
                  .toList();
              return ListView(padding: const EdgeInsets.all(20), children: [
                const AppHeader('Customer'),
                const SizedBox(height: 18),
                const Text('Track shipment', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('Your shipment data, updated by our operations team.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5)),
                const SizedBox(height: 18),
                  if (!snap.hasData)
                  const Center(child: CircularProgressIndicator())
                else if (cur == null)
                  const Panel(child: Text('You have no shipments yet.'))
                else ...[
                  Panel(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Shipment number', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          Text(cur.id, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      StatusPill(cur.status, solid: true),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  _Timeline(cur),
                  const SizedBox(height: 18),
                  const Text('My shipments', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: const InputDecoration(
                      hintText: 'Search by shipment number',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (shown.isEmpty) const Panel(child: Text('No shipments match your search.')),
                  for (final s in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          onTap: () => setState(() => _selected = s.id),
                          title: Text(s.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(DateFormat('MMM d').format(s.updatedAt)),
                          trailing: StatusPill(s.status),
                        ),
                      ),
                    ),
                ],
              ]);
            },
          ),
        ),
      );
}

class _Timeline extends StatefulWidget {
  const _Timeline(this.shipment);
  final Shipment shipment;
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  late Stream<List<ShipmentEvent>> _events = DataService.events(widget.shipment.id);

  @override
  void didUpdateWidget(_Timeline old) {
    super.didUpdateWidget(old);
    if (old.shipment.id != widget.shipment.id) {
      _events = DataService.events(widget.shipment.id);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ShipmentEvent>>(
        stream: _events,
        builder: (context, snap) {
          final times = <ShipmentStatus, DateTime>{};
          for (final e in snap.data ?? const <ShipmentEvent>[]) {
            times[e.status] = e.at; // events are sorted, the latest one wins
          }
          return Panel(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            child: StatusProgress(current: widget.shipment.status, times: times),
          );
        },
      );
}