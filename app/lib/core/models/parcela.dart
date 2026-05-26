import 'package:freezed_annotation/freezed_annotation.dart';

part 'parcela.freezed.dart';
part 'parcela.g.dart';

@freezed
class Parcela with _$Parcela {
  const factory Parcela({
    required String parcelaId,
    required String cisloParcely,
    required KatastrUzemi katastralniUzemi,
    String? druhPozemku,
    int? druhKod,
    int? vymeraM2,
    @Default(false) bool maOmezeni,
    String? aktualizovano,
    double? distanceM,
  }) = _Parcela;

  factory Parcela.fromJson(Map<String, dynamic> json) =>
      _$ParcelaFromJson(json);
}

@freezed
class KatastrUzemi with _$KatastrUzemi {
  const factory KatastrUzemi({
    int? kod,
    String? nazev,
  }) = _KatastrUzemi;

  factory KatastrUzemi.fromJson(Map<String, dynamic> json) =>
      _$KatastrUzemiFromJson(json);
}
