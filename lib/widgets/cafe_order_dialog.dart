import 'package:flutter/material.dart';

import '../services/canteen_service.dart';

class CafeOrderDetails {
  const CafeOrderDetails({required this.customerName, required this.note});

  final String customerName;
  final String note;
}

/// Single-item order dialog (kept as it was).
Future<CafeOrderDetails?> showCafeOrderDialog(
  BuildContext context,
  CanteenMenuItem item,
) {
  return showDialog<CafeOrderDetails>(
    context: context,
    builder: (_) => _CafeOrderDialog(item: item),
  );
}

/// Cart checkout dialog: shows the cart summary, then asks for a name and an
/// optional note. Returns null if the student cancels.
Future<CafeOrderDetails?> showCafeCartOrderDialog(
  BuildContext context,
  List<CartLine> lines,
) {
  return showDialog<CafeOrderDetails>(
    context: context,
    builder: (_) => _CafeCartOrderDialog(lines: lines),
  );
}

class _CafeOrderDialog extends StatefulWidget {
  const _CafeOrderDialog({required this.item});

  final CanteenMenuItem item;

  @override
  State<_CafeOrderDialog> createState() => _CafeOrderDialogState();
}

class _CafeOrderDialogState extends State<_CafeOrderDialog> {
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Place order: ${widget.item.name}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Who is placing the order?',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Order note (optional)',
                  hintText: 'e.g. Leave it at the customer tables',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Place Order')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      CafeOrderDetails(
        customerName: _nameController.text.trim(),
        note: _noteController.text.trim(),
      ),
    );
  }
}

class _CafeCartOrderDialog extends StatefulWidget {
  const _CafeCartOrderDialog({required this.lines});

  final List<CartLine> lines;

  @override
  State<_CafeCartOrderDialog> createState() => _CafeCartOrderDialogState();
}

class _CafeCartOrderDialogState extends State<_CafeCartOrderDialog> {
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.lines.fold<double>(0, (sum, line) => sum + line.total);
    const boldStyle = TextStyle(fontWeight: FontWeight.bold);

    return AlertDialog(
      title: const Text('Confirm order'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...widget.lines.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${line.quantity} × ${line.item.name}'),
                      ),
                      const SizedBox(width: 12),
                      Text(formatRs(line.total)),
                    ],
                  ),
                ),
              ),
              const Divider(height: 20),
              Row(
                children: [
                  const Expanded(child: Text('Total', style: boldStyle)),
                  Text(formatRs(total), style: boldStyle),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Who is placing the order?',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Order note (optional)',
                  hintText: 'e.g. Leave it at the customer tables',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Confirm')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      CafeOrderDetails(
        customerName: _nameController.text.trim(),
        note: _noteController.text.trim(),
      ),
    );
  }
}
