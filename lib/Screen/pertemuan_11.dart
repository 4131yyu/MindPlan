import 'package:flutter/material.dart';
import '../utility/notification.dart';

class Pertemuan11page extends StatefulWidget {
  const Pertemuan11page({super.key});

  @override
  State<Pertemuan11page> createState() => _Pertemuan11pageState();
}

class _Pertemuan11pageState extends State<Pertemuan11page> {
  final _fromKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  void _submitForm() {
    if (_fromKey.currentState!.validate()) {
      NotificationHelper.showSuccess(
        context: context,
        message: 'Data berhasil dikirim: ${_nameController.text}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Form & validasi'),
        backgroundColor: Colors.teal,
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _fromKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  labelText: 'Nama',
                  hintText: 'Masukan Nama Anda',
                ),
                validator:
                    (value) =>
                        value!.isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  labelText: 'email',
                  hintText: 'Masukan Nama Anda',
                ),
                validator:
                    (value) =>
                        value!.isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  labelText: 'phone',
                  hintText: 'Masukan Nama Anda',
                ),
                validator:
                    (value) =>
                        value!.isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white
                ),
                onPressed: _submitForm, child: Text('kirim')),
            ],
          ),
        ),
      ),
    );
  }
}
