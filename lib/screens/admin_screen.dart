import 'package:flutter/material.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';
import 'invoices_screen.dart';
import 'shipments_screen.dart';
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = AuthService.current?.uid;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const AppHeader('Admin'),
          const SizedBox(height: 18),
          const Text('Manage roles', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Assign a role to each team member.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ShipmentsListScreen())),
                child: const Text('All shipments', style: TextStyle(fontSize: 14)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52), backgroundColor: AppColors.navy),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const InvoicesScreen())),
                child: const Text('All invoices', style: TextStyle(fontSize: 14)),
              ),
            ),
          ]),
          const SizedBox(height: 18),
            OutlinedButton.icon(
            onPressed: () => showChangeCustomerDialog(context),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Change shipment customer'),
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<AppUser>>(
            stream: DataService.allUsers(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              return Column(children: [
                for (final u in snap.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.chip,
                          child: Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                        ),
                        title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: PopupMenuButton<Role>(
                          enabled: u.uid != me, // the admin can't demote himself
                          initialValue: u.role,
                          onSelected: (r) => DataService.setRole(u.uid, r),
                          itemBuilder: (_) => [
                            for (final r in Role.values) PopupMenuItem(value: r, child: Text(r.label)),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border, width: 1.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${u.role.label} ▾',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

Future<void> showChangeCustomerDialog(BuildContext context) async {
  final no = TextEditingController();
  final email = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Change customer'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: no,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Shipment number'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Correct customer email'),
        ),
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          onPressed: () async {
            try {
              await DataService.changeCustomer(
                shipmentNo: no.text.trim().toUpperCase(),
                customerEmail: email.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) showMsg(context, 'Customer updated.');
            } catch (e) {
              if (dialogContext.mounted) showMsg(dialogContext, errorText(e));
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}