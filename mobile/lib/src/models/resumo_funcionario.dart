import 'entrega_epi.dart';
import 'treinamento.dart';
import 'treinamento_realizado.dart';

class ResumoFuncionario {
  final List<EntregaEpi> entregas;
  final List<Treinamento> treinamentos;
  final List<TreinamentoRealizado> realizados;

  const ResumoFuncionario({
    required this.entregas,
    required this.treinamentos,
    required this.realizados,
  });

  int get totalEpisRecebidos =>
      entregas.fold(0, (total, entrega) => total + entrega.quantidade);

  Map<int, TreinamentoRealizado> get ultimasConclusoes {
    final latest = <int, TreinamentoRealizado>{};
    for (final record in realizados) {
      final previous = latest[record.treinamento.id];
      if (previous == null || record.dataConclusao.isAfter(previous.dataConclusao)) {
        latest[record.treinamento.id] = record;
      }
    }
    return latest;
  }

  List<Treinamento> get pendentes {
    final latest = ultimasConclusoes;
    return treinamentos.where((training) {
      final record = latest[training.id];
      return record == null ||
          !const {'VALIDO', 'ALERTA'}.contains(record.status.toUpperCase());
    }).toList();
  }
}
