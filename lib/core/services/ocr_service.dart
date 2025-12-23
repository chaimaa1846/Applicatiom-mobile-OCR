import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';

enum OCRType { mlKit, tesseract }

class OCRService {
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);


  // Fonction principale de reconnaissance.
  // STRATÉGIE HYBRIDE :
  // On choisit le moteur (Google ML Kit ou Tesseract) en fonction du besoin (Langue).
  Future<String> recognizeText(String imagePath, {OCRType type = OCRType.mlKit, String language = 'ara'}) async {
    try {
      if (type == OCRType.tesseract) {
        // CAS 1 : TESSERACT
        // Utilisé spécifiquement pour l'ARABE car ML Kit ne le gère pas bien hors-ligne.
        // Tesseract est un moteur OCR open-source très puissant mais un peu plus lent.
        try {
          final text = await FlutterTesseractOcr.extractText(imagePath, language: language, args: {
            "psm": "3", // Mode de segmentation automatique (Page Segmentation Mode)
            "preserve_interword_spaces": "1", // Garde les espaces
          });
          
          // Nettoyage et vérification
          if (text.isEmpty) {
             debugPrint('OCR Service: Tesseract a renvoyé une chaîne vide.');
          }
          return text;
        } catch (e) {
          // Gestion d'erreur spécifique à Tesseract
          debugPrint('OCR Service: Erreur Tesseract: $e');
          rethrow; // On renvoie l'erreur plus haut pour l'afficher à l'utilisateur
        }
      } else {
        // CAS 2 : GOOGLE ML KIT (Défaut)
        // Utilisé pour les langues Latines (Français, Anglais...).
        // Beaucoup plus rapide et léger que Tesseract sur mobile.
        // 1. Création de l'image d'entrée (InputImage)
        final inputImage = InputImage.fromFilePath(imagePath);
        // 2. Traitement par le modèle ML de Google (Très rapide)
        final recognizedText = await _textRecognizer.processImage(inputImage);
        // 3. Retour du texte brut
        return recognizedText.text; // On renvoie juste le texte brut
      }
    } catch (e) {
      // Catch-all pour éviter le crash total de l'appli
      return "Error recognizing text: $e";
    }
  }

  // NETTOYAGE :
  // Libère la mémoire utilisée par le modèle ML Kit quand on n'en a plus besoin.
  void close() {
    _textRecognizer.close();
  }
}
