import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class Pertemuan10page extends StatelessWidget {
  const Pertemuan10page({super.key});

  Widget _buildskeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.blueGrey,
      highlightColor: Colors.grey[300]!,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder:
            (context, index) => Container(
              height: 80,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;

    return Scaffold(
      appBar: AppBar(
        title: Text('Skeleton & Orientasi'),
        backgroundColor: Colors.lightBlue,
      ),
      body: Column(
        children: [
          Padding(padding: EdgeInsets.all(16),
          child: Text('Mode: ${orientation == Orientation.portrait ? 'Portrait' : 'Landscape'}'
            ),
          ),
          Expanded(child: _buildskeleton()),
        ],
      ),
    );
  }
}