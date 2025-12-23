import 'package:image_picker/image_picker.dart';

class ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  // WRAPPER PATTERN :
  // On encapsule la librairie "image_picker" ici.
  // Comme ça, si on veut ajouter de la gestion d'erreur ou changer de librairie plus tard,
  // on le fait ici et pas dans tous les écrans.
  Future<String?> pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      return image?.path;
    } catch (e) {
      // Handle permissions or other errors
      return null;
    }
  }
}
