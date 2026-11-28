class Dashboard {
  final DateTime dataReferencia;
  final DateTime geradoEm;
  final int diasAlertaEpi;
  final int treinamentosVencidos;
  final double percentualTreinamentosVencidos;
  final int episProximosVencimento;
  final double percentualEpisProximosVencimento;
  final int colaboradoresCertificados;
  final double percentualColaboradoresCertificados;
  final int riscosAltosAtivos;
  final double percentualRiscosAltosAtivos;

  const Dashboard({
    required this.dataReferencia,
    required this.geradoEm,
    required this.diasAlertaEpi,
    required this.treinamentosVencidos,
    required this.percentualTreinamentosVencidos,
    required this.episProximosVencimento,
    required this.percentualEpisProximosVencimento,
    required this.colaboradoresCertificados,
    required this.percentualColaboradoresCertificados,
    required this.riscosAltosAtivos,
    required this.percentualRiscosAltosAtivos,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) => Dashboard(
    dataReferencia: _dateTime(json['dataReferencia'], 'dataReferencia'),
    geradoEm: _dateTime(json['geradoEm'], 'geradoEm'),
    diasAlertaEpi: _int(json['diasAlertaEpi'], 'diasAlertaEpi'),
    treinamentosVencidos: _int(
      json['treinamentosVencidos'],
      'treinamentosVencidos',
    ),
    percentualTreinamentosVencidos: _double(
      json['percentualTreinamentosVencidos'],
      'percentualTreinamentosVencidos',
    ),
    episProximosVencimento: _int(
      json['episProximosVencimento'],
      'episProximosVencimento',
    ),
    percentualEpisProximosVencimento: _double(
      json['percentualEpisProximosVencimento'],
      'percentualEpisProximosVencimento',
    ),
    colaboradoresCertificados: _int(
      json['colaboradoresCertificados'],
      'colaboradoresCertificados',
    ),
    percentualColaboradoresCertificados: _double(
      json['percentualColaboradoresCertificados'],
      'percentualColaboradoresCertificados',
    ),
    riscosAltosAtivos: _int(json['riscosAltosAtivos'], 'riscosAltosAtivos'),
    percentualRiscosAltosAtivos: _double(
      json['percentualRiscosAltosAtivos'],
      'percentualRiscosAltosAtivos',
    ),
  );

  static DateTime _dateTime(Object? value, String field) {
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Campo "$field" ausente ou inválido no dashboard.');
    }
    return DateTime.parse(value);
  }

  static int _int(Object? value, String field) {
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    throw FormatException('Campo "$field" ausente ou inválido no dashboard.');
  }

  static double _double(Object? value, String field) {
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Campo "$field" ausente ou inválido no dashboard.');
  }
}
