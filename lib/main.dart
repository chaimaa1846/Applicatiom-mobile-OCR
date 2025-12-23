import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/services/image_picker_service.dart';
import 'core/services/ocr_service.dart';
import 'data/datasources/database_helper.dart';
import 'data/repositories/ocr_repository.dart';
import 'presentation/viewmodels/home_view_model.dart';
import 'presentation/viewmodels/history_view_model.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/result_screen.dart';
import 'presentation/screens/history_screen.dart';
import 'presentation/screens/qr_scanner_screen.dart';

// Point d'entrée de l'application. 
// "void main" est la première fonction exécutée.
void main() async {
  // S'assure que le moteur Flutter est prêt avant de lancer l'app (nécessaire pour les plugins natifs comme la caméra)
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OCRApp());
}

class OCRApp extends StatelessWidget {
  const OCRApp({super.key});

  @override
  Widget build(BuildContext context) {
    // --- INJECTION DE DÉPENDANCES ---
    // On crée ici les instances uniques (Singletons) de nos services.
    // Ces services seront "distribués" à toute l'application via les Providers.
    final imagePickerService = ImagePickerService(); // Pour prendre des photos
    final ocrService = OCRService();                 // Pour l'intelligence artificielle (Lecture texte)
    final databaseHelper = DatabaseHelper.instance;  // Pour la base de données SQL
    final ocrRepository = OCRRepository(databaseHelper); // Le chef d'orchestre des données

    // --- GESTION D'ÉTAT (PROVIDER) ---
    // MultiProvider permet de rendre nos ViewModels accessibles depuis N'IMPORTE QUEL écran de l'application.
    // C'est le coeur de l'architecture MVVM ici.
    return MultiProvider(
      providers: [
        // On injecte les services dans les ViewModels ici
        ChangeNotifierProvider(create: (_) => HomeViewModel(imagePickerService, ocrRepository)),
        ChangeNotifierProvider(create: (_) => HistoryViewModel(ocrRepository)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false, // Enlève le bandeau "DEBUG" en haut à droite
        title: 'OCR App',
        theme: ThemeData(
          // DÉFINITION DU THÈME CLAIR :
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1A237E), // Couleur principale (Bleu Indigo foncé)
            primary: const Color(0xFF1A237E),   // Utilisé pour les boutons, appbar...
            secondary: const Color(0xFFE91E63), // Couleur secondaire (Rose) pour les accents
            surface: Colors.white,              // Couleur de fond des pages
          ),
          useMaterial3: true, // Utiliser le nouveau design Google Material 3
          fontFamily: 'Roboto', // Police d'écriture par défaut
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            backgroundColor: Color(0xFF1A237E),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A237E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          /* cardTheme: CardTheme(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            margin: const EdgeInsets.all(8),
          ), */
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF3949AB),
            brightness: Brightness.dark,
            surface: const Color(0xFF121212),
          ),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            backgroundColor: Color(0xFF121212),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
        themeMode: ThemeMode.system,
        initialRoute: '/',
        routes: {
          '/': (context) => const HomeScreen(),
          '/history': (context) => const HistoryScreen(),
          '/qr_scan': (context) => const QRScannerScreen(),
        },
        // ROUTAGE DYNAMIQUE :
        // Permet de passer des arguments (comme imagePath) à la page suivante.
        onGenerateRoute: (settings) {
          if (settings.name == '/result') {
            // Récupèration de l'argument (le chemin de la photo)
            final args = settings.arguments as String;
            return MaterialPageRoute(
              builder: (context) => ResultScreen(
                imagePath: args,
                ocrService: ocrService,       // Injection du service
                ocrRepository: ocrRepository, // Injection du repository
              ),
            );
          }
          return null; // Route inconnue
        },
      ),
    );
  }
}
