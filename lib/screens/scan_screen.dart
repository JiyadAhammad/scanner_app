import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../parsers/card_parser.dart';
import '../parsers/passbook_parser.dart';
import '../models/card_details.dart';
import '../models/bank_details.dart';

class ScanScreen extends StatefulWidget {
  final bool isCard;
  const ScanScreen({super.key, required this.isCard});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  File? _imageFile;
  bool _isProcessing = false;
  String _error = '';

  CardDetails? _cardDetails;
  BankDetails? _bankDetails;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _error = '';
          _cardDetails = null;
          _bankDetails = null;
        });
        _processImage();
      }
    } catch (e) {
      setState(() {
        _error = 'Error capturing image: $e';
      });
    }
  }

  Future<void> _processImage() async {
    if (_imageFile == null) return;

    setState(() {
      _isProcessing = true;
      _error = '';
    });

    TextRecognizer? textRecognizer;
    try {
      final inputImage = InputImage.fromFile(_imageFile!);
      textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(
        inputImage,
      );

      String rawText = recognizedText.text;

      if (widget.isCard) {
        _cardDetails = parseCard(rawText);
      } else {
        _bankDetails = parsePassbook(rawText);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      await textRecognizer?.close();
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  String _maskCardNumber(String number) {
    if (number.length < 4) return number;
    String last4 = number.substring(number.length - 4);
    String masked = number
        .substring(0, number.length - 4)
        .replaceAll(RegExp(r'.'), 'X');

    // Group by 4
    String fullMasked = masked + last4;
    return fullMasked
        .replaceAllMapped(RegExp(r'.{1,4}'), (match) => '${match.group(0)} ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCard ? 'Scan Card' : 'Scan Passbook'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_imageFile != null) ...[
              SizedBox(
                height: 250,
                child: Image.file(_imageFile!, fit: BoxFit.contain),
              ),
              const SizedBox(height: 20),
            ],
            if (_isProcessing)
              const Center(child: CircularProgressIndicator())
            else if (_error.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.red.shade100,
                child: Text(
                  _error.contains('Exception: ')
                      ? _error.split('Exception: ').last
                      : _error,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else if (_cardDetails != null)
              _buildCardResults()
            else if (_bankDetails != null)
              _buildPassbookResults()
            else
              const Center(
                child: Text('Please select or capture an image to scan.'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardResults() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Extracted Card Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            ListTile(
              title: const Text('Card Number'),
              subtitle: Text(
                _maskCardNumber(_cardDetails!.cardNumber),
                style: const TextStyle(
                  fontSize: 18,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              title: const Text('Expiry Date'),
              subtitle: Text(
                _cardDetails!.expiryDate.isEmpty
                    ? 'Not Found'
                    : _cardDetails!.expiryDate,
              ),
            ),
            ListTile(
              title: const Text('Card Holder Name'),
              subtitle: Text(_cardDetails!.cardHolderName ?? 'Not Found'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassbookResults() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Extracted Passbook Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            ListTile(
              title: const Text('Account Holder Name'),
              subtitle: Text(_bankDetails!.accountHolderName),
            ),
            ListTile(
              title: const Text('Account Number'),
              subtitle: Text(
                _bankDetails!.accountNumber,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              title: const Text('IFSC Code'),
              subtitle: Text(_bankDetails!.ifscCode ?? 'Not Found'),
            ),
          ],
        ),
      ),
    );
  }
}
