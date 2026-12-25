import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../services/huawei_compat.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlCtrl = TextEditingController();
  bool _checking = false;
  bool? _connected;

  bool _isHuawei = false;
  bool _batteryExempt = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl.text = context.read<ApiService>().backendUrl;
    _checkHuaweiStatus();
  }

  Future<void> _checkHuaweiStatus() async {
    final isHuawei = await HuaweiCompat.isHuaweiDevice;
    final exempt = await HuaweiCompat.isIgnoringBatteryOptimizations;
    if (mounted) {
      setState(() {
        _isHuawei = isHuawei;
        _batteryExempt = exempt;
      });
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _checking = true;
      _connected = null;
    });
    await context.read<ApiService>().setBackendUrl(_urlCtrl.text.trim());
    final ok = await context.read<ApiService>().checkBackendHealth();
    if (mounted) {
      setState(() {
        _checking = false;
        _connected = ok;
      });
      await context.read<DownloadService>().refreshBackendCheck();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(
          backgroundColor: AppTheme.bg,
          title: const Text('Settings',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.t1)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppTheme.t1, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionTitle('Backend Server'),
            const SizedBox(height: 8),
            const Text(
              'Enter the URL of your Wavr backend server to enable YouTube and Spotify downloads.',
              style: TextStyle(fontSize: 13, color: AppTheme.t3, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlCtrl,
              style: const TextStyle(color: AppTheme.t1, fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'http://192.168.1.100:8000',
                prefixIcon: Icon(Icons.dns, color: AppTheme.t3, size: 20),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _checking ? null : _testConnection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.crimson,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Save & Test Connection',
                            style: TextStyle(
                                fontWeight: FontWeight.w700)),
                  ),
                ),
                if (_connected != null) ...[
                  const SizedBox(width: 10),
                  Icon(
                    _connected! ? Icons.check_circle : Icons.error_outline,
                    color: _connected! ? const Color(0xFF1DB954) : AppTheme.crimson,
                    size: 26,
                  ),
                ]
              ],
            ),

            const SizedBox(height: 28),
            _SectionTitle('Setup Instructions'),
            const SizedBox(height: 8),
            _InstructionCard(),

            if (_isHuawei) ...[
              const SizedBox(height: 28),
              _SectionTitle('Huawei Device Detected'),
              const SizedBox(height: 8),
              _HuaweiBatteryCard(
                isExempt: _batteryExempt,
                onRequestExempt: () async {
                  await HuaweiCompat.requestIgnoreBatteryOptimizations();
                  // Re-check after the user returns from the system dialog
                  await Future.delayed(const Duration(milliseconds: 500));
                  _checkHuaweiStatus();
                },
                onOpenLaunchSettings:
                    HuaweiCompat.openHuaweiLaunchSettings,
              ),
            ],

            const SizedBox(height: 28),
            _SectionTitle('About'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bg2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('Wavr',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.crimson)),
                      SizedBox(width: 6),
                      Text('v1.0.0',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.t3)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Free music streaming powered by Jamendo (Creative Commons). '
                    'Download from YouTube & Spotify via the backend server.',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.t3, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.t3,
            letterSpacing: 1.2),
      );
}

class _InstructionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._steps.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(right: 8, top: 1),
                        decoration: const BoxDecoration(
                          color: AppTheme.crimsonSoft,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${_steps.indexOf(s) + 1}',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.crimson),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          s,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.t2,
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      );

  static const _steps = [
    'Install Python 3.10+ on your computer',
    'Run: pip install -r requirements.txt',
    'Run: python server.py',
    'Find your computer\'s local IP (e.g. 192.168.1.100)',
    'Enter http://YOUR_IP:8000 above and test the connection',
    'Make sure your phone is on the same WiFi network',
  ];
}

class _HuaweiBatteryCard extends StatelessWidget {
  final bool isExempt;
  final VoidCallback onRequestExempt;
  final VoidCallback onOpenLaunchSettings;

  const _HuaweiBatteryCard({
    required this.isExempt,
    required this.onRequestExempt,
    required this.onOpenLaunchSettings,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExempt
                ? const Color(0xFF1DB954).withOpacity(0.25)
                : AppTheme.crimson.withOpacity(0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isExempt ? Icons.check_circle : Icons.battery_alert,
                  color: isExempt
                      ? const Color(0xFF1DB954)
                      : AppTheme.crimson,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isExempt
                        ? 'Background playback protected'
                        : 'Background playback may be interrupted',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.t1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Huawei devices aggressively stop background apps to save '
              'battery. Allow Wavr to ignore battery optimization so music '
              'keeps playing with the screen off or the app minimized.',
              style: TextStyle(fontSize: 12, color: AppTheme.t3, height: 1.4),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (!isExempt)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onRequestExempt,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.crimson,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text('Allow background playback',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (!isExempt) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpenLaunchSettings,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.t2,
                      side: const BorderSide(color: AppTheme.border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Text('App launch settings',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
