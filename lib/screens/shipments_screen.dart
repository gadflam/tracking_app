import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

/// Admin: all shipments with customer email, added date and status.
class ShipmentsListScreen extends StatefulWidget {
  const ShipmentsListScreen({super.key});
  @override
  State<ShipmentsListScreen> createState() => _ShipmentsListScreenState();
}

class _ShipmentsListScreenState extends State<ShipmentsListScreen> {
  late final Stream<List<Shipment>> _shipments = DataService.allShipments();
  late final Stream<List<AppUser>> _users = DataService.allUsers();
  String _q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('All shipments'),
          backgroundColor: AppColors.bg,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: StreamBuilder<List<AppUser>>(
            stream: _users,
            builder: (context, usersSnap) {
              final emails = {for (final u in usersSnap.data ?? <AppUser>[]) u.uid: u.email};
              return StreamBuilder<List<Shipment>>(
                stream: _shipments,
                builder: (context, snap) {
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final q = _q.trim().toLowerCase();
                  final list = snap.data!
                      .where((s) =>
                          s.id.toLowerCase().contains(q) ||
                          (emails[s.customerId] ?? '').toLowerCase().contains(q))
                      .toList();
                  return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
                    TextField(
                      onChanged: (v) => setState(() => _q = v),
                      decoration: const InputDecoration(
                        hintText: 'Search by shipment number or email',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (list.isEmpty) const Panel(child: Text('No shipments found.')),
                    for (final s in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ShipmentDetailScreen(
                                  shipment: s,
                                  email: emails[s.customerId] ?? '—',
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(s.id, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    Text(emails[s.customerId] ?? '—',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                                    const SizedBox(height: 2),
                                    Text('Added ${DateFormat('MMM d, yyyy').format(s.createdAt)}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                  ]),
                                ),
                                StatusPill(s.status),
                              ]),
                            ),
                          ),
                        ),
                      ),
                  ]);
                },
              );
            },
          ),
        ),
      );
}

/// One shipment: details + when its status changed, and from what to what.
class ShipmentDetailScreen extends StatefulWidget {
  const ShipmentDetailScreen({super.key, required this.shipment, required this.email});
  final Shipment shipment;
  final String email;
  @override
  State<ShipmentDetailScreen> createState() => _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends State<ShipmentDetailScreen> {
  late final Stream<List<ShipmentEvent>> _events = DataService.events(widget.shipment.id);

  @override
  Widget build(BuildContext context) {
    final s = widget.shipment;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipment details'),
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Shipment number', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    Text(s.id, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  ]),
                ),
                StatusPill(s.status, solid: true),
              ]),
              const SizedBox(height: 16),
              const Text('Customer', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(widget.email, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              const Text('Added', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(DateFormat('MMM d, yyyy · HH:mm').format(s.createdAt),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<ShipmentEvent>>(
            stream: _events,
            builder: (context, snap) {
              final times = <ShipmentStatus, DateTime>{};
              for (final e in snap.data ?? const <ShipmentEvent>[]) {
                times[e.status] = e.at;
              }
              return Panel(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                child: StatusProgress(current: s.status, times: times),
              );
            },
          ),
          const SizedBox(height: 18),
          const Text('Status history', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          StreamBuilder<List<ShipmentEvent>>(
            stream: _events,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final events = snap.data!;
              if (events.isEmpty) {
                return const Panel(child: Text('No status changes recorded yet.'));
              }
              return Panel(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                child: Column(children: [
                  // newest first
                  for (var i = events.length - 1; i >= 0; i--) ...[
                    _HistoryRow(
                      title: i == 0
                          ? 'Started as ${events[i].status.label}'
                          : '${events[i - 1].status.label}  →  ${events[i].status.label}',
                      time: events[i].at,
                    ),
                    if (i != 0) const SizedBox(height: 20),
                  ],
                ]),
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.title, required this.time});
  final String title;
  final DateTime time;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.chip),
          child: const Icon(Icons.swap_horiz, size: 16, color: AppColors.blue),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            Text(DateFormat('MMM d, yyyy · HH:mm').format(time),
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ),
      ]);
}

