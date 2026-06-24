enum Gender { male, female }

extension GenderExtension on Gender {
  String get label {
    switch (this) {
      case Gender.male:
        return 'Laki-laki';
      case Gender.female:
        return 'Perempuan';
    }
  }
}

Gender genderFromString(String value) {
  switch (value.toLowerCase()) {
    case 'male':
    case 'laki-laki':
    case 'laki_laki':
    case 'pria':
      return Gender.male;

    case 'female':
    case 'perempuan':
    case 'wanita':
      return Gender.female;

    default:
      return Gender.male;
  }
}
