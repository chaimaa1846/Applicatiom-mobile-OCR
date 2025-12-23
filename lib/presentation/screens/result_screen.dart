import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/result_view_model.dart';
import '../../core/services/ocr_service.dart';
import '../../data/repositories/ocr_repository.dart';

class ResultScreen extends StatelessWidget {
  final String imagePath;
  final OCRService ocrService;
  final OCRRepository ocrRepository;

  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.ocrService,
    required this.ocrRepository,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ResultViewModel(ocrService, ocrRepository),
      child: _ResultScreenContent(imagePath: imagePath),
    );
  }
}

class _ResultScreenContent extends StatefulWidget {
  final String imagePath;
  const _ResultScreenContent({required this.imagePath});

  @override
  State<_ResultScreenContent> createState() => _ResultScreenContentState();
}

class _ResultScreenContentState extends State<_ResultScreenContent> with SingleTickerProviderStateMixin {
  late TextEditingController _textController;
  late TabController _tabController;
  
  // DÉTECTION ARABE (REGEX) :
  // Vérifie si le texte contient des caractères arabes (Unicode 0600-06FF)
  // pour changer l'alignement du texte (Droite à Gauche).
  bool _isArabic(String text) {
    if (text.isEmpty) return false;
    final arabicRegex = RegExp(r'[\u0600-\u06FF]');
    return arabicRegex.hasMatch(text);
  }

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _tabController = TabController(length: 2, vsync: this);
    
    // START PROCESSING :
    // Dès que l'écran s'ouvre, on lance le traitement d'image (OCR)
    // "addPostFrameCallback" attend que l'écran soit dessiné pour lancer le calcul lourd.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ResultViewModel>(context, listen: false).processImage(widget.imagePath);
    });
  }

  // NETTOYAGE MÉMOIRE :
  // Dispose est appelé quand l'écran est fermé.
  // On doit "tuer" les contrôleurs pour ne pas laisser de fuites de mémoire.
  @override
  void dispose() {
    _textController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // CONSUMER :
    // C'est la partie MAGIQUE.
    // Le "Consumer" écoute le ViewModel. Dès que "notifyListeners()" est appelé dans le ViewModel,
    // ce bout de code se relance AUTOMATIQUEMENT pour mettre à jour l'affichage (ex: remplacer le loader par le texte).
    return Consumer<ResultViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.extractedText != _textController.text && !viewModel.isProcessing) {
           if (_textController.text.isEmpty && viewModel.extractedText.isNotEmpty) {
             _textController.text = viewModel.extractedText;
           }
        }

        return Scaffold(
          appBar: AppBar(
            // APP BAR (Barre du haut) :
            appBar: AppBar(
              title: const Text('Résultat'),
              // ONGLETS (TABS) :
              // Permet de basculer entre l'image originale et le texte extrait.
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.white, // La ligne sous l'onglet actif
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                tabs: const [
                  Tab(icon: Icon(Icons.image), text: "Original"),
                  Tab(icon: Icon(Icons.text_fields), text: "Texte Extrait"),
                ],
              ),
            actions: [
               // Language Toggle
              PopupMenuButton<OCRType>(
                icon: const Icon(Icons.language),
                tooltip: "Change Language",
                onSelected: (OCRType type) {
                  viewModel.retryWithLanguage(type);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Switching to ${type == OCRType.mlKit ? "Latin" : "Arabic"}...')),
                  );
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<OCRType>>[
                  const PopupMenuItem<OCRType>(
                    value: OCRType.mlKit,
                    child: Text('Latine / English'),
                  ),
                  const PopupMenuItem<OCRType>(
                    value: OCRType.tesseract,
                    child: Text('Arabe / Arabic'),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.save_alt),
                onPressed: () async {
                   viewModel.updateText(_textController.text);
                   await viewModel.saveRecord();
                   if (context.mounted) {
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text('Saved to History')),
                     );
                   }
                },
              ),
            ],
          ),
          body: viewModel.isProcessing
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 20),
                      Text("Processing..."),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                  // ONGLET 1 : L'IMAGE ORIGINALE
                  // Container noir pour faire ressortir la photo
                  Container(
                    color: Colors.black,
                    // INTERACTIVE VIEWER :
                    // Permet de zoomer et de déplacer l'image avec les doigts (Pinch to zoom).
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4,
                      child: Image.file(File(widget.imagePath), fit: BoxFit.contain),
                    ),
                  ),
                  // ONGLET 2 : LE TEXTE EXTRAIT
                  Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              // CHAMP DE TEXTE EDITABLE :
                              // L'utilisateur peut corriger les fautes de l'IA ici.
                              Expanded(
                                child: TextField(
                                  controller: _textController,
                                  maxLines: null, // Permet un nombre illimité de lignes
                                  expands: true,  // Prend toute la hauteur disponible
                                  // Direction du texte adaptative (Droite à gauche pour l'arabe)
                                  textDirection: _isArabic(_textController.text) ? TextDirection.rtl : TextDirection.ltr,
                                  textAlign: _isArabic(_textController.text) ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontSize: 16, height: 1.5),
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    filled: true,
                                    hintText: 'Aucun texte extrait...',
                                  ),
                                  onChanged: (val) {
                                    setState(() {}); // Rebuild for text direction
                                    viewModel.updateText(val); // Sauvegarde temporaire
                                  },
                                ),
                              ),
                                if (_textController.text.isEmpty && !viewModel.isProcessing)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                         viewModel.retryWithLanguage(OCRType.tesseract);
                                         ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Tentative en Arabe...')),
                                          );
                                      },
                                      icon: const Icon(Icons.language),
                                      label: const Text("Texte vide ? Essayer en Arabe"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amber.shade100,
                                        foregroundColor: Colors.brown,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                         Container(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              OutlinedButton.icon(
                                onPressed: viewModel.copyToClipboard,
                                icon: const Icon(Icons.copy),
                                label: const Text("Copy"),
                              ),
                              ElevatedButton.icon(
                                onPressed: viewModel.shareText,
                                icon: const Icon(Icons.share),
                                label: const Text("Share"),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}
