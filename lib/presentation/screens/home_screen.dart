import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/home_view_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  @override
  Widget build(BuildContext context) {
    // 1. Accès au ViewModel :
    // On utilise "Provider.of" pour récupérer l'instance de notre logique
    // Cela nous permet d'appeler les méthodes comme "pickImage..."
    final viewModel = Provider.of<HomeViewModel>(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Stack(
        children: [
          // DESIGN DE FOND (Onde bleue) :
          // Création d'un conteneur qui prend 35% de la hauteur de l'écran
          Container(
            height: MediaQuery.of(context).size.height * 0.35,
            decoration: BoxDecoration(
              gradient: LinearGradient( // Dégradé de couleurs
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark 
                  ? [Colors.black, const Color(0xFF1A237E)] // Couleurs si mode sombre
                  : [const Color(0xFF1A237E), const Color(0xFF3949AB)], // Couleurs si mode clair
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30), // Arrondi en bas à gauche
                bottomRight: Radius.circular(30), // Arrondi en bas à droite
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome Back!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'OCR Scanner',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.history, color: Colors.white),
                          onPressed: () {
                            Navigator.pushNamed(context, '/history');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Text(
                    'What would you like to do?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 30),
                  // GRILLE DE BOUTONS (Grid) :
                  // Affiche les options (Scan, Galerie, QR) sur 2 colonnes
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 2, // 2 colonnes
                      crossAxisSpacing: 16, // Espace horizontal entre les cartes
                      mainAxisSpacing: 16, // Espace vertical entre les cartes
                      children: [
                        // BOUTON SCANNER CAMÉRA
                        _buildActionCard(
                          context,
                          icon: Icons.camera_alt_rounded,
                          label: 'Scan Document',
                          color: Colors.orange,
                          onTap: () async {
                            // 2. Action Utilisateur :
                            // Quand on clique, on appelle le ViewModel qui fait tout le travail "sale" (ouvrir caméra, etc.)
                            final path = await viewModel.pickImageFromCamera();
                            if (path != null && context.mounted) {
                              // 3. Navigation :
                              // Une fois qu'on a l'image, on change d'écran vers le résultat
                              Navigator.pushNamed(context, '/result', arguments: path);
                            }
                          },
                        ),
                        // BOUTON IMPORT GALERIE
                        _buildActionCard(
                          context,
                          icon: Icons.photo_library_rounded,
                          label: 'Import Gallery',
                          color: Colors.teal,
                          onTap: () async {
                            final path = await viewModel.pickImageFromGallery();
                            if (path != null && context.mounted) {
                              Navigator.pushNamed(context, '/result', arguments: path);
                            }
                          },
                        ),
                        // BOUTON SCAN QR CODE
                        _buildActionCard(
                          context,
                          icon: Icons.qr_code_scanner_rounded,
                          label: 'Scan QR/Code-barres',
                          color: Colors.purple,
                          onTap: () async {
                            debugPrint('QR Debug: Navigating to scanner');
                            // On attend le résultat de l'écran de scan
                            final result = await Navigator.pushNamed(context, '/qr_scan');
                            debugPrint('QR Debug: Returned from scanner with: $result');
                            
                            // Si on a un résultat valide
                            if (result != null && result is String && context.mounted) {
                              await viewModel.saveQRResult(result); // Sauvegarde auto
                              if (context.mounted) {
                                _showScanResult(context, result); // Affiche le popup
                              }
                            } else {
                               debugPrint('QR Debug: Result was null or not a string or context unmounted');
                            }
                          },
                        ),
                        // Add more features later if needed (e.g., PDF)
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // LOADER (ROND DE CHARGEMENT) :
          // Superposé au reste de l'écran (Stack).
          // Ne s'affiche que si viewModel.isLoading est vrai.
          if (viewModel.isLoading)
            Container(
              color: Colors.black54, // Fond semi-transparent
              child: const Center(
                child: CircularProgressIndicator(), // Le rond qui tourne
              ),
            ),
        ],
      ),
    );
  }

  // WIDGET REUTILISABLE (CARTE) :
  // Plutôt que de copier-coller le code pour les 3 boutons, on fait une fonction qui fabrique le bouton.
  // Ça rend le code plus propre (DRY: Don't Repeat Yourself).
  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shadowColor: color.withOpacity(0.4),
      surfaceTintColor: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // POPUP RESULTAT (DIALOG) :
  // Affiche le résultat du QR code dans une petite fenêtre par-dessus l'écran.
  void _showScanResult(BuildContext context, String data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scan Result'),
        content: SelectableText(data),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
               // TODO: Add proper URL launching or copy to clipboard
               // For now just close
               Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
