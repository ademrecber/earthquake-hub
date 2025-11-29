class CountryEntity {
  final String code;
  final String nameEn;
  final String nameTr;
  final bool isSelected;

  const CountryEntity({
    required this.code,
    required this.nameEn,
    required this.nameTr,
    required this.isSelected,
  });

  CountryEntity copyWith({
    String? code,
    String? nameEn,
    String? nameTr,
    bool? isSelected,
  }) {
    return CountryEntity(
      code: code ?? this.code,
      nameEn: nameEn ?? this.nameEn,
      nameTr: nameTr ?? this.nameTr,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  static List<CountryEntity> getDefaultCountries() {
    return [
      const CountryEntity(code: 'GLOBAL', nameEn: 'Global', nameTr: 'Küresel', isSelected: true),
      const CountryEntity(code: 'TR', nameEn: 'Turkey', nameTr: 'Türkiye', isSelected: true),
      const CountryEntity(code: 'US', nameEn: 'United States', nameTr: 'Amerika', isSelected: true),
      const CountryEntity(code: 'JP', nameEn: 'Japan', nameTr: 'Japonya', isSelected: true),
      const CountryEntity(code: 'IT', nameEn: 'Italy', nameTr: 'İtalya', isSelected: false),
      const CountryEntity(code: 'GR', nameEn: 'Greece', nameTr: 'Yunanistan', isSelected: false),
      const CountryEntity(code: 'CL', nameEn: 'Chile', nameTr: 'Şili', isSelected: false),
      const CountryEntity(code: 'MX', nameEn: 'Mexico', nameTr: 'Meksika', isSelected: false),
      const CountryEntity(code: 'ID', nameEn: 'Indonesia', nameTr: 'Endonezya', isSelected: false),
      const CountryEntity(code: 'PH', nameEn: 'Philippines', nameTr: 'Filipinler', isSelected: false),
      const CountryEntity(code: 'NZ', nameEn: 'New Zealand', nameTr: 'Yeni Zelanda', isSelected: false),
      const CountryEntity(code: 'IR', nameEn: 'Iran', nameTr: 'İran', isSelected: false),
      const CountryEntity(code: 'CN', nameEn: 'China', nameTr: 'Çin', isSelected: false),
      const CountryEntity(code: 'IN', nameEn: 'India', nameTr: 'Hindistan', isSelected: false),
      const CountryEntity(code: 'AF', nameEn: 'Afghanistan', nameTr: 'Afganistan', isSelected: false),
      const CountryEntity(code: 'AL', nameEn: 'Albania', nameTr: 'Arnavutluk', isSelected: false),
      const CountryEntity(code: 'PE', nameEn: 'Peru', nameTr: 'Peru', isSelected: false),
      const CountryEntity(code: 'EC', nameEn: 'Ecuador', nameTr: 'Ekvador', isSelected: false),
      const CountryEntity(code: 'GT', nameEn: 'Guatemala', nameTr: 'Guatemala', isSelected: false),
      const CountryEntity(code: 'CR', nameEn: 'Costa Rica', nameTr: 'Kosta Rika', isSelected: false),
      const CountryEntity(code: 'PA', nameEn: 'Panama', nameTr: 'Panama', isSelected: false),
    ];
  }
}