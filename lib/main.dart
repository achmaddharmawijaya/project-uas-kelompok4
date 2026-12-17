import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'viewmodels/mata_kuliah_viewmodel.dart';
import 'viewmodels/tugas_viewmodel.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AplikasiPengelolaTugas());
}

class AplikasiPengelolaTugas extends StatelessWidget {
  const AplikasiPengelolaTugas({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => MataKuliahViewModel(),
        ),
        ChangeNotifierProvider(
          create: (_) => TugasViewModel(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Pengelola Tugas Kuliah',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF7F8FA),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF42658A),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF263445),
            elevation: 0,
            centerTitle: false,
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
