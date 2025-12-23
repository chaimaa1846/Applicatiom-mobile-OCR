import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import '../../core/services/ocr_service.dart';
import '../../data/repositories/ocr_repository.dart';
import '../../data/models/ocr_record.dart';

class ResultViewModel extends ChangeNotifier {
  final OCRService _ocrService;
  final OCRRepository _ocrRepository;

  ResultViewModel(this._ocrService, this._ocrRepository);

  String _extractedText = "";
  // Encapsulation : On expose seulement la lecture (get), personne ne peut modifier le texte directement de l'extérieur.
  String get extractedText => _extractedText;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing; // Pour afficher le loader pendant l'OCR

  String? _currentImagePath;
  String? get currentImagePath => _currentImagePath;
  
  OCRType _currentType = OCRType.mlKit;
  OCRType get currentType => _currentType;

  Future<void> processImage(String imagePath, {OCRType type = OCRType.mlKit}) async {
    _currentImagePath = imagePath;
    _currentType = type;
    _isProcessing = true;
    _extractedText = ""; 
    notifyListeners(); // Affiche le chargement à l'écran

    // Determine language based on type for simplicity for now
    String lang = (type == OCRType.tesseract) ? 'ara' : 'lat';

    // Appel asynchrone au service OCR (C'est ici que l'IA travaille)
    _extractedText = await _ocrService.recognizeText(imagePath, type: type, language: lang);
    _isProcessing = false;
    notifyListeners(); // Met à jour l'écran avec le texte trouvé
  }
  
  // RELANCER EN CHANGEANT DE LANGUE :
  // Si le premier résultat est mauvais (ex: charabia en latin alors que c'est de l'arabe),
  // l'utilisateur clique sur le bouton et on rappelle processImage avec le nouveau type.
  Future<void> retryWithLanguage(OCRType type) async {
    if (_currentImagePath != null) {
      await processImage(_currentImagePath!, type: type);
    }
  }

  // MODIFICATION MANUELLE :
  // Si l'utilisateur corrige le texte dans le champ texte, on met à jour notre variable locale.
  void updateText(String newText) {
    _extractedText = newText;
    notifyListeners();
  }

  // PRESSE-PAPIERS :
  // Copie le texte pour pouvoir le coller ailleurs (WhatsApp, Notes...).
  Future<void> copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _extractedText));
  }

  // PARTAGE :
  // Ouvre le menu de partage natif du téléphone (Android/iOS).
  Future<void> shareText() async {
    if (_extractedText.isNotEmpty) {
      await Share.share(_extractedText);
    }
  }

  // SAUVEGARDE EN BASE :
  // Crée un objet OCRRecord avec toutes les infos et demande au Repository de le stocker.
  Future<void> saveRecord() async {
    if (_currentImagePath != null && _extractedText.isNotEmpty) {
      final record = OCRRecord(
        imagePath: _currentImagePath!,
        extractedText: _extractedText,
        date: DateTime.now(),
      );
      await _ocrRepository.saveRecord(record);
    }
  }
}
