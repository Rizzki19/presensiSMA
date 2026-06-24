import 'package:flutter/material.dart';
import 'package:presen_app/core/services/profile_local_service.dart';

class StudentListScreen extends StatelessWidget {
  const StudentListScreen({super.key});

  static const Color primaryBlue = Color(0xFF174EA6);
  static const Color backgroundColor = Color(0xFFF4F8FF);
  static const Color textDark = Color(0xFF101828);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Data Siswa',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: FutureBuilder<List<ProfileLocalData>>(
        future: ProfileLocalService.getUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('Tidak dapat memuat data siswa.'));
          }

          final students = snapshot.data!
              .where((user) => user.role.toLowerCase() != 'admin')
              .toList();

          if (students.isEmpty) {
            return const Center(child: Text('Belum ada siswa terdaftar.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: students.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final student = students[index];

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      student.position,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Email: ${student.email}'),
                    const SizedBox(height: 4),
                    Text('NISN: ${student.nisn}'),
                    const SizedBox(height: 4),
                    Text(
                      'Telepon: ${student.phone.isNotEmpty ? student.phone : '-'}',
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
