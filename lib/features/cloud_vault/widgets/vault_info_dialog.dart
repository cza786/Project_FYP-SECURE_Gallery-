import 'package:flutter/material.dart';
import 'package:secure_gallery/core/constants/colors.dart';

class VaultInfoDialog extends StatelessWidget {
  const VaultInfoDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Row(
        children: [
          Icon(Icons.architecture, color: Colors.blueAccent),
          SizedBox(width: 10),
          Expanded(child: Text('System Architecture', style: TextStyle(color: Colors.white, fontSize: 18))),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("1. Data Workflow 🔄"),
              _buildWorkflowStep("📱 Source (Mobile)", "Image selected from Gallery/Storage."),
              _buildArrowDown(),
              _buildWorkflowStep("⚙️ Processing (In-Memory)", "Generates Key (PBKDF2) \nChecks Salt \nEncrypts Data (XOR Stream)"),
              _buildArrowDown(),
              _buildWorkflowStep("☁️ Destination (Supabase)", "Encrypted Blob -> 'vault' Bucket\nMetadata -> 'vault_files' Table"),
              
              const Divider(color: Colors.grey, height: 30),

              _buildSectionTitle("2. Technical Specs 🛠️"),
              _buildTechItem("Encryption Algo", "Symmetric XOR Stream Cipher"),
              _buildTechItem("Key Derivation", "PBKDF2 (HMAC-SHA256)"),
              _buildTechItem("Iterations", "10,000 Rounds"),
              _buildTechItem("Salt Storage", "PostgreSQL: user_profiles table"),
              
              const Divider(color: Colors.grey, height: 30),

              _buildSectionTitle("3. Security Guarantee 🔒"),
              const Text(
                "• No Raw Data enters the cloud.\n• Encryption Keys are NEVER stored.\n• Files are fully unreadable without your Password.",
                style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: AppColors.primary)),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }

  Widget _buildWorkflowStep(String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildArrowDown() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Icon(Icons.arrow_downward, color: Colors.grey, size: 16),
      ),
    );
  }

  Widget _buildTechItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text("• $label: ", style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Expanded(child: Text(value, style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontFamily: 'monospace'))),
        ],
      ),
    );
  }
}
