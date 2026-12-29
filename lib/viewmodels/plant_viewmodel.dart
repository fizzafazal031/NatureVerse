import 'package:flutter/foundation.dart';
import 'package:nature_verse/models/plant_model.dart';
import 'package:nature_verse/repositories/plant_repository.dart';

/// ViewModel exposing categorized plant catalog state for Plant views.
class PlantViewModel extends ChangeNotifier {
  PlantViewModel({PlantRepository? repository})
      : _repository = repository ?? PlantRepository();

  final PlantRepository _repository;

  String _selectedType = 'All';

  String get selectedType => _selectedType;

  List<PlantModel> get plants => _selectedType == 'All'
      ? _repository.getAllPlants()
      : _repository.getPlantsByType(_selectedType);

  void selectType(String type) {
    if (_selectedType == type) return;
    _selectedType = type;
    notifyListeners();
  }
}
