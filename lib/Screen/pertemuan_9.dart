import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class Pertemuan9page extends StatefulWidget {
  const Pertemuan9page({super.key});

  @override
  State<Pertemuan9page> createState() => _Pertemuan9pageState();
}

class _Pertemuan9pageState extends State<Pertemuan9page> {
  Uint8List? _imageData;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageData = bytes;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Custom Text & Image Picker'),
        backgroundColor: Colors.cyan,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Hello Flutter',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                  color: Colors.redAccent,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                'Ini adalah custom text',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                  color: Colors.cyan,
                ),
              ),
              SizedBox(height: 50),
              _imageData != null
                  ? Image.memory(_imageData!, height: 600)
                  : Text('belum ada gambar'),
              SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                  foregroundColor: Colors.white,
                ),
                onPressed: _pickImage,
                child: Text('Pilih Gambar dari Galeri'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
