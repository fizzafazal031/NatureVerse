import 'package:flutter/foundation.dart';
import 'package:nature_verse/models/animal_model.dart';
import 'package:nature_verse/repositories/animal_repository.dart';

/// ViewModel exposing categorized animal catalog state for Animal views.
class AnimalViewModel extends ChangeNotifier {
  AnimalViewModel({AnimalRepository? repository})
      : _repository = repository ?? AnimalRepository();

  final AnimalRepository _repository;

  String _selectedType = 'All';

  String get selectedType => _selectedType;

  List<AnimalModel> get animals => _selectedType == 'All'
      ? _repository.getAllAnimals()
      : _repository.getAnimalsByType(_selectedType);

  void selectType(String type) {
    if (_selectedType == type) return;
    _selectedType = type;
    notifyListeners();
  }
}
