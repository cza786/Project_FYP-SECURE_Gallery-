import 'package:flutter/material.dart';
import 'package:secure_gallery/core/services/encryption_service.dart';
import 'package:secure_gallery/core/services/biometric_service.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class PinAuthScreen extends StatefulWidget {
  final String title;
  final bool allowBiometric;

  const PinAuthScreen({
    super.key,
    this.title = 'Enter PIN',
    this.allowBiometric = true,
  });

  @override
  State<PinAuthScreen> createState() => _PinAuthScreenState();
}

class _PinAuthScreenState extends State<PinAuthScreen> {
  String _pin = '';
  bool _isLoading = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    if (widget.allowBiometric) {
      _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    final isAvailable = await BiometricService.isAvailable();
    if (!isAvailable || !mounted) return;

    await Future.delayed(const Duration(milliseconds: 500));

    final authenticated = await BiometricService.authenticate();
    if (authenticated && mounted) {
      Navigator.pop(context, true);
    }
  }

  void _onNumberTap(String number) {
    if (_isLoading) return;

    setState(() {
      _hasError = false;
      if (_pin.length < 4) {
        _pin += number;
        if (_pin.length == 4) {
          _verifyPin();
        }
      }
    });
  }

  void _onDeleteTap() {
    if (_isLoading) return;

    setState(() {
      _hasError = false;
      if (_pin.isNotEmpty) {
        _pin = _pin.substring(0, _pin.length - 1);
      }
    });
  }

  Future<void> _verifyPin() async {
    setState(() {
      _isLoading = true;
    });

    final isValid = await EncryptionService.verifyPin(_pin);

    if (!mounted) return;

    if (isValid) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _pin = '';
        _isLoading = false;
        _hasError = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Incorrect PIN'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          const Spacer(),
          Icon(
            Icons.lock,
            size: 80,
            color: _hasError ? AppColors.error :AppColors.primary,
          ),
          const SizedBox(height: 32),
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 48),
          _buildPinDots(_pin),
          const SizedBox(height: 24),
          if (widget.allowBiometric)
            TextButton.icon(
              onPressed: _tryBiometric,
              icon: const Icon(Icons.fingerprint),
              label: const Text('Use Biometric'),
            ),
          const Spacer(),
          _buildNumberPad(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildPinDots(String pin) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        return Container(
          width: 20,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index < pin.length
                ? (_hasError ? AppColors.error : AppColors.primary)
                : Colors.transparent,
            border: Border.all(
              color: _hasError ? AppColors.error : AppColors.primary,
              width: 2,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNumberPad() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          _buildNumberRow(['1', '2', '3']),
          const SizedBox(height: 16),
          _buildNumberRow(['4', '5', '6']),
          const SizedBox(height: 16),
          _buildNumberRow(['7', '8', '9']),
          const SizedBox(height: 16),
          _buildNumberRow(['', '0', 'delete']),
        ],
      ),
    );
  }

  Widget _buildNumberRow(List<String> numbers) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: numbers.map((number) {
        if (number.isEmpty) {
          return const SizedBox(width: 80, height: 80);
        }

        if (number == 'delete') {
          return _buildNumberButton(
            label: '',
            icon: Icons.backspace_outlined,
            onTap: _onDeleteTap,
          );
        }

        return _buildNumberButton(
          label: number,
          onTap: () => _onNumberTap(number),
        );
      }).toList(),
    );
  }

  Widget _buildNumberButton({
    String? label,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.surfaceLight,
            width: 2,
          ),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, color: AppColors.textPrimary, size: 28)
              : Text(
                  label!,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}
