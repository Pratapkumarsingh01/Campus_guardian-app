import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import '../../../services/api_client.dart';
import '../../widgets/app_button.dart';
import '../../widgets/success_toast.dart';
import '../../widgets/error_dialog.dart';

class PatrolSystemScreen extends ConsumerStatefulWidget {
  const PatrolSystemScreen({super.key});

  @override
  ConsumerState<PatrolSystemScreen> createState() => _PatrolSystemScreenState();
}

class _PatrolSystemScreenState extends ConsumerState<PatrolSystemScreen> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? qrController;
  bool _isScanning = false;

  @override
  void dispose() {
    qrController?.dispose();
    super.dispose();
  }

  void _onQRViewCreated(QRViewController controller) {
    qrController = controller;
    controller.scannedDataStream.listen((scanData) {
      if (!_isScanning && scanData.code != null) {
        _isScanning = true;
        _scanCheckpoint(scanData.code!);
      }
    });
  }

  Future<void> _scanCheckpoint(String qrCode) async {
    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.post(
        '/patrols/scan',
        data: {'qr_code': qrCode},
      );

      if (response.statusCode == 200) {
        if (mounted) {
          SuccessToast.show(
            context,
            message: 'Checkpoint scanned successfully',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Scan Error',
          message: 'Failed to scan checkpoint: ${e.toString()}',
        );
      }
    } finally {
      Future.delayed(const Duration(seconds: 2), () {
        _isScanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patrol System'),
      ),
      body: Column(
        children: [
          Expanded(
            child: QRView(
              key: qrKey,
              onQRViewCreated: _onQRViewCreated,
              overlay: QrScannerOverlayShape(
                borderColor: Colors.green,
                borderRadius: 10,
                borderLength: 30,
                borderWidth: 10,
                cutOutSize: 250,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'Scan QR code at checkpoint',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  text: 'View History',
                  icon: Icons.history,
                  onPressed: () {
                    // TODO: Navigate to history
                  },
                  isOutlined: true,
                  width: double.infinity,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

