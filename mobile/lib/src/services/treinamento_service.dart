import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/treinamento.dart';
import '../models/treinamento_realizado.dart';
import 'api_client.dart';

class TreinamentoService {
  final ApiClient _api = ApiClient.instance;

  Future<List<Treinamento>> buscarTreinamentos() async {
    final response = await _api.get('treinamentos');
    _api.requireStatus(response, const [200], fallback: 'Erro ao carregar treinamentos.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return json
        .map((item) => Treinamento.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<TreinamentoRealizado>> buscarHistorico({int? usuarioId}) async {
    final response = await _api.get('treinamentos/historico');
    _api.requireStatus(response, const [200], fallback: 'Erro ao carregar o histórico de treinamentos.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    final records = json
        .map((item) => TreinamentoRealizado.fromJson(item as Map<String, dynamic>))
        .toList();
    if (usuarioId == null) return records;
    return records.where((record) => record.usuarioId == usuarioId).toList();
  }

  Future<void> cadastrar({
    required String nome,
    required String norma,
    required String descricao,
    required int cargaHoraria,
    required int validadeMeses,
    required int participantes,
    required List<int> usuarioIds,
  }) async {
    final response = await _api.post(
      'treinamentos',
      body: {
        'nome': nome,
        'norma': norma,
        'descricao': descricao,
        'cargaHoraria': cargaHoraria,
        'validade': validadeMeses,
        'participantes': participantes,
        'status': 'ATIVO',
        'usuarioIds': usuarioIds,
      },
    );
    _api.requireStatus(response, const [201, 200], fallback: 'Erro ao cadastrar treinamento.');
  }

  Future<void> registrarConclusao({
    required int treinamentoId,
    required int usuarioId,
    required DateTime dataConclusao,
    required int cargaHoraria,
    required String instrutor,
    required String conteudoProgramatico,
    required String nomeArquivo,
    required Uint8List bytesCertificado,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _api.uri('treinamentos/historico'),
    );
    request.headers.addAll(_api.headers(json: false));
    request.files.add(
      http.MultipartFile.fromString(
        'dados',
        jsonEncode({
          'treinamentoId': treinamentoId,
          'usuarioId': usuarioId,
          'dataConclusao': _isoDate(dataConclusao),
          'cargaHoraria': cargaHoraria,
          'instrutor': instrutor.trim(),
          'conteudoProgramatico': conteudoProgramatico.trim(),
        }),
        contentType: MediaType('application', 'json'),
      ),
    );
    request.files.add(
      http.MultipartFile.fromBytes(
        'certificado',
        bytesCertificado,
        filename: nomeArquivo,
        contentType: _contentType(nomeArquivo),
      ),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    _api.requireStatus(response, const [201], fallback: 'Não foi possível registrar a conclusão.');
  }

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  MediaType? _contentType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    return switch (extension) {
      'pdf' => MediaType('application', 'pdf'),
      'png' => MediaType('image', 'png'),
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'gif' => MediaType('image', 'gif'),
      'bmp' => MediaType('image', 'bmp'),
      'webp' => MediaType('image', 'webp'),
      _ => null,
    };
  }
}
