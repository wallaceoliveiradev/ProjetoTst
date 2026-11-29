package br.com.projetotst_api.service;

import br.com.projetotst_api.dto.EntregaEpiRequest;
import br.com.projetotst_api.dto.EntregaEpiResponse;
import br.com.projetotst_api.dto.DevolucaoEpiRequest;
import br.com.projetotst_api.entity.EntregaEpi;
import br.com.projetotst_api.entity.EntregaEpiItem;
import br.com.projetotst_api.entity.Epis;
import br.com.projetotst_api.entity.Usuario;
import br.com.projetotst_api.repository.EntregaEpiRepository;
import br.com.projetotst_api.repository.EntregaEpiItemRepository;
import br.com.projetotst_api.repository.EpisRepository;
import br.com.projetotst_api.repository.UsuarioRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.LocalDate;
import java.util.*;

@Service
public class EntregaEpiService {
    private final EntregaEpiRepository entregas;
    private final EntregaEpiItemRepository itensEntrega;
    private final EpisRepository epis;
    private final UsuarioRepository usuarios;
    private final Clock clock;

    public EntregaEpiService(EntregaEpiRepository entregas, EntregaEpiItemRepository itensEntrega,
                             EpisRepository epis,
                             UsuarioRepository usuarios, Clock clock) {
        this.entregas = entregas;
        this.itensEntrega = itensEntrega;
        this.epis = epis;
        this.usuarios = usuarios;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<EntregaEpiResponse> listar() {
        return entregas.findAllByOrderByDataEntregaDescIdDesc().stream()
                .map(EntregaEpiResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public List<EntregaEpiResponse> listarDoUsuario(String email) {
        return entregas.findAllByUsuario_EmailIgnoreCaseOrderByDataEntregaDescIdDesc(email)
                .stream().map(EntregaEpiResponse::from).toList();
    }

    @Transactional
    public void devolver(String email, DevolucaoEpiRequest request) {
        Set<Long> itensProcessados = new HashSet<>();
        for (DevolucaoEpiRequest.Item devolucao : request.itens()) {
            if (!itensProcessados.add(devolucao.itemId())) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                        "O mesmo lote não pode aparecer mais de uma vez na devolução.");
            }
            EntregaEpiItem item = itensEntrega.findByIdForUpdate(devolucao.itemId())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                            "Unidade de EPI não encontrada."));
            if (!item.getEntrega().getUsuario().getEmail().equalsIgnoreCase(email)) {
                throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                        "Unidade de EPI não encontrada.");
            }
            int quantidadeDevolvida = item.getQuantidadeDevolvida() == null
                    ? 0 : item.getQuantidadeDevolvida();
            int emPosse = item.getQuantidade() - quantidadeDevolvida;
            if (devolucao.quantidade() > emPosse) {
                throw new ResponseStatusException(HttpStatus.CONFLICT,
                        "A quantidade informada excede as unidades deste lote que ainda estão em sua posse.");
            }
            item.setQuantidadeDevolvida(quantidadeDevolvida + devolucao.quantidade());
        }
    }

    @Transactional
    public EntregaEpiResponse criar(EntregaEpiRequest request) {
        return salvar(null, request);
    }

    @Transactional
    public EntregaEpiResponse atualizar(Long id, EntregaEpiRequest request) {
        return salvar(id, request);
    }

    @Transactional
    public void excluir(Long id) {
        EntregaEpi entrega = entregas.findByIdForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Entrega não encontrada."));
        validarSemDevolucoes(entrega);
        restaurarEstoque(entrega);
        entregas.delete(entrega);
    }

    private EntregaEpiResponse salvar(Long id, EntregaEpiRequest request) {
        EntregaEpi entrega;
        if (id == null) {
            entrega = new EntregaEpi(usuarioAtivo(request.funcionarioId()),
                    request.dataEntrega(), request.observacoes());
        } else {
            entrega = entregas.findByIdForUpdate(id)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Entrega não encontrada."));
            validarSemDevolucoes(entrega);
            restaurarEstoque(entrega);
            entrega.getItens().clear();
            entrega.setUsuario(usuarioAtivo(request.funcionarioId()));
            entrega.setDataEntrega(request.dataEntrega());
            entrega.setObservacoes(request.observacoes());
        }

        Map<String, Integer> solicitados = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
        for (EntregaEpiRequest.Item item : request.itens()) {
            String nome = item.nome().trim();
            if (solicitados.putIfAbsent(nome, item.quantidade()) != null) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                        "Cada EPI deve aparecer uma única vez na entrega.");
            }
        }

        for (var solicitado : solicitados.entrySet()) {
            int restante = solicitado.getValue();
            List<Epis> lotes = epis.findAllByNomeForUpdate(solicitado.getKey()).stream()
                    .filter(lote -> lote.getQuantidade() > 0
                            && !lote.getValidade().isBefore(LocalDate.now(clock)))
                    .toList();
            int disponivel = lotes.stream().mapToInt(Epis::getQuantidade).sum();
            if (disponivel < restante) {
                throw new ResponseStatusException(HttpStatus.CONFLICT,
                        "Estoque insuficiente para " + solicitado.getKey() + ". Disponível: " + disponivel + ".");
            }
            for (Epis lote : lotes) {
                if (restante == 0) break;
                int retirada = Math.min(restante, lote.getQuantidade());
                lote.setQuantidade(lote.getQuantidade() - retirada);
                entrega.adicionarItem(new EntregaEpiItem(lote, retirada));
                restante -= retirada;
            }
        }
        return EntregaEpiResponse.from(entregas.save(entrega));
    }

    private void validarSemDevolucoes(EntregaEpi entrega) {
        if (entrega.getItens().stream().anyMatch(item ->
                item.getQuantidadeDevolvida() != null && item.getQuantidadeDevolvida() > 0)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "Não é possível alterar ou excluir uma entrega que possui devoluções registradas.");
        }
    }

    private void restaurarEstoque(EntregaEpi entrega) {
        for (EntregaEpiItem item : entrega.getItens()) {
            List<Epis> loteBloqueado = epis.findAllByNomeForUpdate(item.getEpi().getNome());
            Epis lote = loteBloqueado.stream()
                    .filter(candidato -> candidato.getId().equals(item.getEpi().getId()))
                    .findFirst()
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.CONFLICT,
                            "Não foi possível restaurar o estoque do EPI vinculado."));
            lote.setQuantidade(lote.getQuantidade() + item.getQuantidade());
        }
    }

    private Usuario usuarioAtivo(Long id) {
        Usuario usuario = usuarios.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Funcionário não encontrado."));
        if (!"ATIVO".equalsIgnoreCase(usuario.getStatus())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Somente usuários ativos podem receber EPI.");
        }
        return usuario;
    }
}
