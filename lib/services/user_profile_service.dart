import 'package:shared_preferences/shared_preferences.dart';

class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  static const _keyGender = 'profile_gender';
  static const _keyPeople = 'profile_people';
  static const _keyMaxCookMinutes = 'profile_max_cook_minutes';
  static const _keyAllergens = 'profile_allergens';
  static const _keyCustomAvoidFoods = 'profile_custom_avoid_foods';
  static const _keyOnboardingDone = 'profile_onboarding_done';

  String _gender = '未回答';
  int _people = 1;
  int _maxCookMinutes = 0;
  List<String> _allergens = [];
  List<String> _customAvoidFoods = [];
  bool _isOnboardingDone = false;

  String get gender => _gender;
  int get people => _people;
  int get maxCookMinutes => _maxCookMinutes;
  List<String> get allergens => List.unmodifiable(_allergens);
  List<String> get customAvoidFoods => List.unmodifiable(_customAvoidFoods);
  bool get isOnboardingDone => _isOnboardingDone;
  List<String> get allAvoidFoods => [..._allergens, ..._customAvoidFoods];

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _gender = prefs.getString(_keyGender) ?? '未回答';
    _people = prefs.getInt(_keyPeople) ?? 1;
    _maxCookMinutes = prefs.getInt(_keyMaxCookMinutes) ?? 0;
    _allergens = prefs.getStringList(_keyAllergens) ?? [];
    _customAvoidFoods = prefs.getStringList(_keyCustomAvoidFoods) ?? [];
    _isOnboardingDone = prefs.getBool(_keyOnboardingDone) ?? false;
  }

  Future<void> saveGender(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyGender, value);
    _gender = value;
  }

  Future<void> savePeople(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyPeople, value);
    _people = value;
  }

  Future<void> saveMaxCookMinutes(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyMaxCookMinutes, value);
    _maxCookMinutes = value;
  }

  Future<void> saveAllergens(List<String> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyAllergens, value);
    _allergens = List.from(value);
  }

  Future<void> saveCustomAvoidFoods(List<String> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyCustomAvoidFoods, value);
    _customAvoidFoods = List.from(value);
  }

  Future<void> markOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, true);
    _isOnboardingDone = true;
  }
}
