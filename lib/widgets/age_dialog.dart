import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class AgeDialog extends StatefulWidget {
  final int? initialAge;
  final bool isDark;

  const AgeDialog({
    super.key,
    required this.initialAge,
    required this.isDark,
  });

  @override
  State<AgeDialog> createState() => _AgeDialogState();
}

class _AgeDialogState extends State<AgeDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialAge?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 0 || value > 120) {
      setState(() => _errorText = 'Masukkan usia antara 0 dan 120 tahun.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? AppColors.textDark : AppColors.textLight;
    return AlertDialog(
      backgroundColor:
          widget.isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Usia Pengguna',
        style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
      ),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        autofocus: true,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: 'Masukkan usia',
          suffixText: 'tahun',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
