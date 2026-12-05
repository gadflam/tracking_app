import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

/// Read-only list of invoices.
/// standalone = true: the Accountant's home screen. false: opened by Admin.
class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key, this.standalone = false});
  final bool standalone;
  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String _q = '';
  late final Stream<List<Invoice>> _invoices = DataService.invoices();

  Future<void> _open(Invoice i) async {
    try {
      final url = await DataService.invoiceUrl(i.path);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) showMsg(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.standalone ? null : AppBar(title: const Text('All invoices')),
        body: SafeArea(
          child: StreamBuilder<List<Invoice>>(
            stream: _invoices,
            builder: (context, snap) {
              final q = _q.toLowerCase();
              final list = (snap.data ?? [])
                  .where((i) => i.fileName.toLowerCase().contains(q) || i.shipmentNo.toLowerCase().contains(q))
                  .toList();
              return ListView(padding: const EdgeInsets.all(20), children: [
                if (widget.standalone) ...[
                  const AppHeader('Accountant'),
                  const SizedBox(height: 18),
                  const Text('Invoices', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text('Read only. Uploaded by the operations team.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted)),
                  const SizedBox(height: 18),
                ],
                TextField(
                  onChanged: (v) => setState(() => _q = v),
                  decoration: const InputDecoration(
                    hintText: 'Search invoice or shipment number',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 14),
                if (!snap.hasData)
                  const Center(child: CircularProgressIndicator())
                else if (list.isEmpty)
                  const Panel(child: Text('No invoices found.')),
                for (final i in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        onTap: () => _open(i),
                        leading: const Icon(Icons.description_outlined, color: AppColors.blue),
                        title: Text(i.fileName,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('Shipment ${i.shipmentNo} · ${DateFormat('MMM d').format(i.createdAt)}'),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ),
      );
}
