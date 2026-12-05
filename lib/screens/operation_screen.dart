import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

class OperationScreen extends StatefulWidget {
  const OperationScreen({super.key});
  @override
  State<OperationScreen> createState() => _OperationScreenState();
}

class _Hit {
  _Hit(this.shipment, this.email);
  final Shipment shipment;
  final String email;
}

class _OperationScreenState extends State<OperationScreen> {
  final _no = TextEditingController();
  final _email = TextEditingController();
  ShipmentStatus? _status;
  bool _busy = false;
  Timer? _noTimer, _emailTimer;
  List<_Hit> _noHits = [];
  List<AppUser> _emailHits = [];
  List<Shipment>? _ofCustomer; // null = hidden
  Shipment? _current; // the shipment whose number is typed, if it exists
  bool _isNew = false; // the typed number doesn't exist yet


  @override
  void dispose() {
    _noTimer?.cancel();
    _emailTimer?.cancel();
    _no.dispose();
    _email.dispose();
    super.dispose();
  }

  String get _shipmentNo => _no.text.trim().toUpperCase();

    // Loads the current status of the typed shipment number.
  Future<void> _loadCurrent() async {
    final no = _shipmentNo;
    if (no.isEmpty) {
      setState(() {
        _current = null;
        _isNew = false;
      });
      return;
    }
    try {
      final s = await DataService.getShipment(no);
      if (!mounted || no != _shipmentNo) return;
      setState(() {
        _current = s;
        _isNew = s == null;
      });
    } catch (_) {}
  }

  // Typing a shipment number: suggest matching numbers with their customer email.
  void _onNoChanged(String v) {
    _noTimer?.cancel();
    if (v.trim().isEmpty) {
      setState(() {
        _noHits = [];
        _current = null;
        _isNew = false;
      });
      return;
    }
    _noTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        _loadCurrent();
        final list = await DataService.searchShipments(v);            
        final hits = await Future.wait(
          list.map((s) async => _Hit(s, await DataService.emailOf(s.customerId))),
        );
        if (!mounted || _no.text != v) return;
        setState(() => _noHits = hits);
      } catch (_) {}
    });
  }

  // Typing an email: suggest matching customers.
  void _onEmailChanged(String v) {
    _emailTimer?.cancel();
    setState(() {
      _ofCustomer = null;
      if (v.trim().isEmpty) _emailHits = [];
    });
    if (v.trim().isEmpty) return;
    _emailTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final list = await DataService.searchCustomers(v);
        if (!mounted || _email.text != v) return;
        setState(() => _emailHits = list);
      } catch (_) {}
    });
  }

  Future<void> _pickCustomer(AppUser u) async {
    _email.text = u.email;
    setState(() => _emailHits = []);
    try {
      final l = await DataService.shipmentsOf(u.uid);
      if (mounted && _email.text == u.email) setState(() => _ofCustomer = l);
    } catch (e) {
      if (mounted) showMsg(context, errorText(e));
    }
  }

  void _pickHit(_Hit h) {
    _no.text = h.shipment.id;
    _loadCurrent();
    _email.text = h.email;
    setState(() {
      _noHits = [];
      _emailHits = [];
      _ofCustomer = null;
    });
  }

  void _pickOwn(Shipment s) {
    _no.text = s.id;
    _loadCurrent();
    setState(() => _ofCustomer = null);
  }

  Future<void> _update() async {
    if (_shipmentNo.isEmpty || _status == null) {
      showMsg(context, 'Enter the shipment number and choose a status.');
      return;
    }
    if (_email.text.trim().isEmpty) {
      showMsg(context, 'Enter the customer email.');
      return;
    }
    setState(() => _busy = true);
    try {
      await DataService.updateStatus(
        shipmentNo: _shipmentNo,
        status: _status!,
        customerEmail: _email.text,
      );
      if (mounted) showMsg(context, 'Shipment $_shipmentNo updated to ${_status!.label}.');
      _loadCurrent();
    } catch (e) {
      if (mounted) showMsg(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    if (_shipmentNo.isEmpty) {
      showMsg(context, 'Enter the shipment number first.');
      return;
    }
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      withData: true,
    );
    final file = res?.files.single;
    if (file == null || file.bytes == null) return;
    setState(() => _busy = true);
    try {
      await DataService.uploadInvoice(shipmentNo: _shipmentNo, fileName: file.name, bytes: file.bytes!);
      if (mounted) showMsg(context, 'Invoice uploaded for $_shipmentNo.');
    } catch (e) {
      if (mounted) showMsg(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _box(List<Widget> children) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border, width: 1.5),
          ),
          child: Column(children: children),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ofC = _ofCustomer;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const AppHeader('Operation'),
          const SizedBox(height: 18),
          const Text('Update shipment', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Enter the shipment number and choose where it is now.',
              style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5)),
          const SizedBox(height: 18),
          TextField(
            controller: _no,
            onChanged: _onNoChanged,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Shipment number'),
          ),
          if (_noHits.isNotEmpty)
            _box([
              for (final h in _noHits)
                ListTile(
                  dense: true,
                  onTap: () => _pickHit(h),
                  title: Text(h.shipment.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(h.email.isEmpty ? '—' : h.email),
                  trailing: StatusPill(h.shipment.status),
                ),
            ]),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            onChanged: _onEmailChanged,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Customer email'),
          ),
          if (_emailHits.isNotEmpty)
            _box([
              for (final u in _emailHits)
                ListTile(
                  dense: true,
                  onTap: () => _pickCustomer(u),
                  leading: const Icon(Icons.person_outline),
                  title: Text(u.email, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(u.name),
                ),
            ]),
          if (ofC != null) ...[
            const SizedBox(height: 10),
            Text(
              ofC.isEmpty
                  ? 'No shipments yet. A new shipment will be created for this customer.'
                  : 'Shipments of this customer. Tap one to choose it:',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (ofC.isNotEmpty)
              _box([
                for (final s in ofC)
                  ListTile(
                    dense: true,
                    onTap: () => _pickOwn(s),
                    title: Text(s.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: StatusPill(s.status),
                  ),
              ]),
          ],
          const SizedBox(height: 18),
                    if (_current != null)
            Panel(
              child: Row(children: [
                const Expanded(
                  child: Text('Current status', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
                StatusPill(_current!.status, solid: true),
              ]),
            )
          else if (_isNew && _shipmentNo.isNotEmpty)
            const Panel(
              child: Text('New shipment. It will be created for this customer.',
                  style: TextStyle(fontSize: 13)),
            ),
          if (_current != null || (_isNew && _shipmentNo.isNotEmpty)) const SizedBox(height: 18),const Text('Status',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 8),
          for (final s in ShipmentStatus.values)
            _StatusTile(status: s, selected: _status == s, onTap: () => setState(() => _status = s)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _update,
            child: _busy
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : const Text('Update status'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _upload,
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('Upload invoice'),
          ),
        ]),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.status, required this.selected, required this.onTap});
  final ShipmentStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.blue : AppColors.border;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? const Color(0xFFEAF1FF) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: color),
              const SizedBox(width: 14),
              Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(status.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(status.hint, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}