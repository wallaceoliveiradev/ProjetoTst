import '../models/entrega_epi.dart';
import '../models/resumo_funcionario.dart';
import '../models/treinamento.dart';
import '../models/treinamento_realizado.dart';
import 'entrega_epi_service.dart';
import 'treinamento_service.dart';

class ResumoFuncionarioService {
  Future<ResumoFuncionario> buscar() async {
    final trainingService = TreinamentoService();
    final results = await Future.wait<Object>([
      EntregaEpiService().buscarMinhas(),
      trainingService.buscarTreinamentos(),
      trainingService.buscarHistorico(),
    ]);
    return ResumoFuncionario(
      entregas: results[0] as List<EntregaEpi>,
      treinamentos: results[1] as List<Treinamento>,
      realizados: results[2] as List<TreinamentoRealizado>,
    );
  }
}
