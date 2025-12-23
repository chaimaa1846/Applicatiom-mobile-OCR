import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/image_picker_service.dart';
import '../../data/repositories/ocr_repository.dart';
import '../../data/models/ocr_record.dart';

// VIEWMODEL (MVVM) :
// Cette classe gère l'état de l'écran d'accueil.
// Elle hérite de 'ChangeNotifier' pour pouvoir dire à la Vue : "Hey, j'ai changé, redessine-toi !"
class HomeViewModel extends ChangeNotifier {
  final ImagePickerService _imagePickerService;
  final OCRRepository _ocrRepository;

  HomeViewModel(this._imagePickerService, this._ocrRepository); // Injection de dépendances (Propre !)

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // MÉTHODE CAMÉRA :
  // Ouvre l'appareil photo, attend que l'utilisateur prenne une photo,
  // et retourne le chemin du fichier sur le téléphone.
  Future<String?> pickImageFromCamera() async {
    _isLoading = true;
    notifyListeners(); // 1. On dit à la Vue d'afficher le rond de chargement
    final path = await _imagePickerService.pickImage(ImageSource.camera);
    _isLoading = false;
    notifyListeners(); // 2. On dit à la Vue que c'est fini, elle cache le rond
    return path;
  }

  // MÉTHODE GALERIE :
  // Comme pour la caméra, mais ouvre la galerie d'images.
  Future<String?> pickImageFromGallery() async {
    _isLoading = true;
    notifyListeners();
    final path = await _imagePickerService.pickImage(ImageSource.gallery);
    _isLoading = false;
    notifyListeners();
    return path;
  }

  // SAUVEGARDE QR :
  // Créé un enregistrement spécial pour les QR codes et le sauvegarde en base.
  Future<void> saveQRResult(String data) async {
    final record = OCRRecord(
      extractedText: data,
      date: DateTime.now(),
      type: 'QR',
      imagePath: null, // No image for QR
    );
    await _ocrRepository.saveRecord(record);
  }
}
