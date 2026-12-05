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

class _OperationScreenState extends State<OperationScreen> {
  final _no = TextEditingController();
  final _email = TextEditingController();
  ShipmentStatus? _status;
  bool _busy = false;

  String get _shipmentNo => _no.text.trim().toUpperCase();

  Future<void> _update() async {
    if (_shipmentNo.isEmpty || _status == null) {
      showMsg(context, 'Enter the shipment number and choose a status.');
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

  @override
  Widget build(BuildContext context) => Scaffold(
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
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Shipment number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Customer email (new shipments only)',
              ),
            ),
            const SizedBox(height: 18),
            const Text('Status',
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
