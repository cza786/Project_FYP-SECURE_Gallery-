import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:secure_gallery/core/constants/colors.dart';
import 'package:secure_gallery/features/cloud_vault/services/cloud_auth_service.dart';
import 'package:secure_gallery/core/services/encryption_service.dart';

class EncryptionProcessDialog extends StatefulWidget {
  final String title; // "Upload" or "Download"
  final String masterPassword;
  final CloudAuthService authService;

  const EncryptionProcessDialog({
    super.key,
    required this.title,
    required this.masterPassword,
    required this.authService,
  });

  @override
  State<EncryptionProcessDialog> createState() => _EncryptionProcessDialogState();
}

class _EncryptionProcessDialogState extends State<EncryptionProcessDialog> {
  int _currentStep = 0;
  // Steps: 
  // 0: Init
  // 1: Key Derivation (Password + Salt)
  // 2: Encryption/Decryption (Data + Key)
  // 3: Cloud Transfer
  // 4: Complete

  String _log = "";
  String _derivedKey = "Waiting...";
  String _saltPreview = "Fetching...";
  String _dataPreview = "File Data: [BINARY]";
  bool _isEncrypting = true; // derived from title

  @override
  void initState() {
    super.initState();
    _isEncrypting = widget.title == 'Upload';
    _startProcess();
  }

  void _addLog(String text) {
    if (mounted) {
      setState(() {
        _log += "$text\n";
      });
    }
  }

  Future<void> _startProcess() async {
    // Phase 1: Key Derivation
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _currentStep = 1);
    _addLog("Phase 1: Key Generation Started...");
    
    try {
      // Get Salt
      _addLog("Fetching User Salt...");
      final salt = await widget.authService.getUserSalt();
      setState(() {
        _saltPreview = base64Encode(salt).substring(0, 10) + "...";
      });
      await Future.delayed(const Duration(milliseconds: 800));

      // Derive Key
      _addLog("Mixing Password + Salt...");
      await Future.delayed(const Duration(milliseconds: 800));
      
      _addLog("Running PBKDF2 (10,000 rounds)...");
      final keyBytes = EncryptionService.deriveKeyFromPassword(
        widget.masterPassword,
        salt,
      );
      final keyString = base64Encode(keyBytes);
      
      setState(() {
        _derivedKey = keyString;
      });
      _addLog("Key Generated Successfully!");
      
      // Phase 2: Data Transformation
      await Future.delayed(const Duration(seconds: 1));
      setState(() => _currentStep = 2);
      
      if (_isEncrypting) {
        _addLog("Phase 2: Encryption Started...");
        _addLog("Loading Raw File Data...");
        await Future.delayed(const Duration(milliseconds: 800));
        
        // Simulate Data Scrambling
        setState(() => _dataPreview = "RAW: 0x89 0x50 0x4E 0x47 0x0D...");
        _addLog("Applying Key XOR...");
        await Future.delayed(const Duration(milliseconds: 800));
        
        setState(() => _dataPreview = "ENC: 0xA3 0x1F 0x99 0xB2 0x4C... (GARBAGE)");
        _addLog("Data Scrambled Successfully!");
      } else {
        _addLog("Phase 2: Decryption Started...");
        _addLog("Receiving Encrypted Data...");
        await Future.delayed(const Duration(milliseconds: 800));
        
        setState(() => _dataPreview = "ENC: 0xA3 0x1F 0x99 0xB2 0x4C... (GARBAGE)");
        _addLog("Applying Key XOR...");
        await Future.delayed(const Duration(milliseconds: 800));

        setState(() => _dataPreview = "RAW: 0x89 0x50 0x4E 0x47 0x0D... (READABLE)");
        _addLog("Data Restored Successfully!");
      }

      // Phase 3: Cloud Transfer
      await Future.delayed(const Duration(seconds: 1));
      setState(() => _currentStep = 3);
      _addLog(_isEncrypting ? "Phase 3: Uploading Loop..." : "Phase 3: Downloading Loop...");
      await Future.delayed(const Duration(seconds: 1));
      
      _addLog("Ready to Execute.");
      setState(() => _currentStep = 4);

    } catch (e) {
      _addLog("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      title: Text(
        '${widget.title} Security Inspector',
        style: const TextStyle(color: Colors.white),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stepper
              Row(
                children: [
                  _buildStepIcon(1, Icons.vpn_key),
                  _buildstepLine(),
                  _buildStepIcon(2, Icons.lock),
                  _buildstepLine(),
                  _buildStepIcon(3, Icons.cloud),
                ],
              ),
              const SizedBox(height: 20),

              // Visual Area
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    if (_currentStep == 1) ...[
                      const Icon(Icons.science, size: 40, color: Colors.amber),
                      const SizedBox(height: 8),
                      Text("Password + Salt = Key", style: TextStyle(color: Colors.grey[400])),
                      const SizedBox(height: 8),
                      Text("Salt: $_saltPreview", style: const TextStyle(color: Colors.blueAccent, fontFamily: 'monospace')),
                      const SizedBox(height: 4),
                      Text("Key: ${_derivedKey.substring(0, min(15, _derivedKey.length))}...", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                    ],
                    if (_currentStep == 2) ...[
                      Icon(_isEncrypting ? Icons.lock_outline : Icons.lock_open, size: 40, color: Colors.cyan),
                      const SizedBox(height: 8),
                      Text(_isEncrypting ? "Encrypting Data..." : "Decrypting Data...", style: TextStyle(color: Colors.grey[400])),
                      const SizedBox(height: 8),
                      Text(_dataPreview, style: TextStyle(color: _isEncrypting ? Colors.redAccent : Colors.greenAccent, fontFamily: 'monospace')),
                    ],
                    if (_currentStep >= 3) ...[
                      const Icon(Icons.cloud_sync, size: 40, color: Colors.purpleAccent),
                      const SizedBox(height: 8),
                      Text(_isEncrypting ? "Secure Upload Ready" : "Local Save Ready", style: TextStyle(color: Colors.grey[400])),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),
              
              // Technical Details Box (New)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blueGrey[900],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blueGrey[700]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("📝 Technical Details", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _buildTechRow("Algorithm:", "PBKDF2 (HMAC-SHA256)"),
                    _buildTechRow("Key Iterations:", "10,000 Rounds"),
                    _buildTechRow("Encryption:", "Symmetric XOR Stream"),
                    if (_currentStep >= 3)
                       _buildTechRow("Storage Target:", "Supabase Bucket: 'vault'"),
                    if (_currentStep >= 3)
                       _buildTechRow("Metadata Table:", "public.vault_files"),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text("System Log:", style: TextStyle(color: Colors.white70, fontSize: 12)),
              Container(
                height: 100,
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: SingleChildScrollView(
                  reverse: true,
                  child: Text(
                    _log,
                    style: const TextStyle(color: Colors.green, fontFamily: 'monospace', fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (_currentStep == 4)
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Proceed'),
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context, false), // Cancel
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
      ],
    );
  }
  
  Widget _buildTechRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildStepIcon(int step, IconData icon) {
    final isActive = _currentStep >= step;
    final isCurrent = _currentStep == step;
    return CircleAvatar(
      radius: 20,
      backgroundColor: isActive ? AppColors.primary : Colors.grey[700],
      child: isCurrent 
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
        : Icon(icon, color: Colors.white, size: 18),
    );
  }

  Widget _buildstepLine() {
    return Expanded(
      child: Container(
        height: 2,
        color: Colors.grey[700],
      ),
    );
  }
}
