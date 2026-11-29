import { CommonModule } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { Component, DestroyRef, OnDestroy, OnInit, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { ActivatedRoute } from '@angular/router';
import { finalize, interval, Subscription, TimeoutError, timeout } from 'rxjs';
import { FormsModule, NgForm } from '@angular/forms';
import {
  HistoricoTreinamento,
  ParametroTreinamento,
  RegistroConclusaoTreinamento,
  StatusHistoricoTreinamento,
  Treinamento,
} from './treinamento.model';
import { TreinamentoService, TreinamentoRequest } from '../../services/Treinamento.service';
import { AuthService } from '../../services/auth.service';
import { UsuarioApi, UsuarioApiService } from '../../services/usuario-api.service';

type AbaTreinamentos = 'cadastrados' | 'novo' | 'certificados' | 'reciclagens' | 'validades';

@Component({
  selector: 'app-treinamentos',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './treinamentos.html',
  styleUrl: './treinamentos.scss',
})
export class Treinamentos implements OnDestroy, OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);
  constructor(
    public authService: AuthService,
    private treinamentoService: TreinamentoService,
    private usuarioApiService: UsuarioApiService,
  ) {}

  private readonly abaSelecionada = signal<AbaTreinamentos>('cadastrados');
  get abaAtiva(): AbaTreinamentos {
    return this.abaSelecionada();
  }
  set abaAtiva(valor: AbaTreinamentos) {
    this.abaSelecionada.set(valor);
  }
  salvando = false;
  salvandoRelacionamento = false;
  treinamentoEditando: Treinamento | null = null;
  treinamentoRelacionando: Treinamento | null = null;
  colaboradoresRelacionando: number[] = [];
  mensagemErro: string | null = null;
  mensagemSucesso: string | null = null;
  colaboradores = signal<UsuarioApi[]>([]);
  treinamentos = signal<Treinamento[]>([]);
  historico = signal<HistoricoTreinamento[]>([]);
  historicoCarregando = true;
  historicoErro = false;
  parametros = signal<ParametroTreinamento[]>([]);
  arquivoCertificado: File | null = null;
  cicloParaInvalidarId: number | null = null;
  motivoInvalidacao = '';
  parametroEditandoId: number | null = null;
  colaboradoresAbertos = false;
  private atualizacaoHistorico?: Subscription;

  novoTreinamento: Treinamento = this.criarTreinamentoVazio();
  conclusao: RegistroConclusaoTreinamento = this.conclusaoVazia();
  parametroForm = {
    treinamentoId: 0,
    cargo: '',
    validadeMeses: 12,
    diasAntecedenciaAlerta: 60,
  };

  get colaboradoresAtivos(): UsuarioApi[] {
    return this.colaboradores().filter((usuario) => usuario.status === 'ATIVO');
  }

  get colaboradoresRelacionadosAoTreinamento(): UsuarioApi[] {
    const treinamento = this.treinamentos().find(
      (item) => item.id === Number(this.conclusao.treinamentoId),
    );
    if (!treinamento) {
      return [];
    }

    const usuariosRelacionados = new Set(treinamento.usuarioIds ?? []);
    return this.colaboradoresAtivos.filter((usuario) => usuariosRelacionados.has(usuario.id));
  }

  get registrosEmReciclagem(): HistoricoTreinamento[] {
    return this.historico().filter(
      (registro) =>
        registro.status === 'ALERTA' ||
        registro.status === 'VENCIDO' ||
        registro.status === 'INVALIDADO',
    );
  }

  statusDoTreinamento(treinamento: Treinamento): string {
    if (this.authService.isAdmin()) {
      return treinamento.status;
    }
    if (this.historicoCarregando) {
      return 'Carregando';
    }
    if (this.historicoErro) {
      return 'Indisponível';
    }

    const possuiConclusaoValida = this.historico().some(
      (registro) =>
        registro.treinamentoId === treinamento.id &&
        (registro.status === 'VALIDO' || registro.status === 'ALERTA'),
    );
    return possuiConclusaoValida ? 'Concluído' : 'Pendente';
  }

  classeStatusTreinamento(treinamento: Treinamento): string {
    const status = this.statusDoTreinamento(treinamento);
    if (status === 'Concluído') return 'treinamento-status-concluido';
    if (status === 'Pendente') return 'treinamento-status-pendente';
    if (status === 'Indisponível') return 'treinamento-status-indisponivel';
    if (status === 'Carregando') return 'treinamento-status-carregando';
    return `treinamento-status-${status.toLowerCase()}`;
  }

  ngOnInit(): void {
    this.carregarTreinamentos();
    this.carregarHistorico();
    this.carregarParametros();
    if (this.authService.isAdmin()) {
      this.carregarColaboradores();
    }
    this.atualizacaoHistorico = interval(5 * 60 * 1000).subscribe(() => this.carregarHistorico());
    this.route.queryParamMap.pipe(takeUntilDestroyed(this.destroyRef)).subscribe((params) => {
      const aba = params.get('aba');
      if (aba === 'certificados' || aba === 'reciclagens') this.selecionarAba(aba);
    });
  }

  ngOnDestroy(): void {
    this.atualizacaoHistorico?.unsubscribe();
  }

  selecionarAba(aba: AbaTreinamentos): void {
    if (aba === 'novo' && !this.authService.isAdmin()) {
      return;
    }
    this.abaAtiva = aba;
    this.mensagemErro = null;
    this.mensagemSucesso = null;
    if (aba === 'novo' && !this.treinamentoEditando) {
      this.novoTreinamento = this.criarTreinamentoVazio();
    }
  }

  abrirFormulario(): void {
    if (!this.authService.isAdmin()) {
      return;
    }
    this.treinamentoEditando = null;
    this.colaboradoresAbertos = false;
    this.novoTreinamento = this.criarTreinamentoVazio();
    this.selecionarAba('novo');
    if (this.colaboradores().length === 0) {
      this.carregarColaboradores();
    }
  }

  fecharFormulario(): void {
    this.colaboradoresAbertos = false;
    this.treinamentoEditando = null;
    this.novoTreinamento = this.criarTreinamentoVazio();
    this.selecionarAba('cadastrados');
  }

  salvarTreinamento(formulario: NgForm): void {
    if (!this.authService.isAdmin() || this.salvando) {
      return;
    }
    if (
      formulario.invalid ||
      this.novoTreinamento.validade < 1 ||
      this.novoTreinamento.cargaHoraria < 1 ||
      this.novoTreinamento.participantes < 0
    ) {
      formulario.control.markAllAsTouched();
      this.mensagemErro = 'Preencha os campos obrigatórios e selecione uma validade.';
      return;
    }
    if (this.treinamentoEditando) {
      this.atualizarTreinamento();
    } else {
      this.criarTreinamento();
    }
  }

  criarTreinamento(): void {
    if (!this.authService.isAdmin()) {
      return;
    }
    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService
      .criar(this.obterDadosTreinamento())
      .pipe(
        timeout({ first: 120_000 }),
        finalize(() => (this.salvando = false)),
      )
      .subscribe({
        next: (treinamento) => {
          this.treinamentos.update((treinamentos) => [...treinamentos, treinamento]);
          this.fecharFormulario();
          this.mensagemSucesso = 'Treinamento salvo com sucesso.';
        },
        error: (erro: HttpErrorResponse | TimeoutError) => {
          if (erro instanceof TimeoutError) {
            this.mensagemErro =
              'A API não respondeu em 2 minutos. Confira a lista de treinamentos antes de tentar novamente para evitar duplicidade.';
            this.carregarTreinamentos();
            return;
          }
          this.definirErro(erro, 'salvar o treinamento');
        },
      });
  }

  atualizarTreinamento(): void {
    const treinamento = this.treinamentoEditando;
    if (!this.authService.isAdmin() || !treinamento) {
      return;
    }
    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService.atualizar(treinamento.id, this.obterDadosTreinamento()).subscribe({
      next: (atualizado) => {
        this.treinamentos.update((lista) =>
          lista.map((item) => (item.id === atualizado.id ? atualizado : item)),
        );
        this.fecharFormulario();
        this.mensagemSucesso = 'Treinamento atualizado com sucesso.';
        this.salvando = false;
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'atualizar o treinamento'),
    });
  }

  editarTreinamento(treinamento: Treinamento): void {
    if (!this.authService.isAdmin()) {
      return;
    }
    this.treinamentoEditando = treinamento;
    this.colaboradoresAbertos = false;
    this.novoTreinamento = { ...treinamento, usuarioIds: [...(treinamento.usuarioIds ?? [])] };
    this.abaAtiva = 'novo';
    if (this.colaboradores().length === 0) {
      this.carregarColaboradores();
    }
  }

  abrirRelacionamento(treinamento: Treinamento): void {
    if (!this.authService.isAdmin()) {
      return;
    }
    this.limparMensagens();
    this.treinamentoRelacionando = treinamento;
    this.colaboradoresRelacionando = [...(treinamento.usuarioIds ?? [])];
    if (this.colaboradores().length === 0) {
      this.carregarColaboradores();
    }
  }

  fecharRelacionamento(): void {
    if (this.salvandoRelacionamento) {
      return;
    }
    this.treinamentoRelacionando = null;
    this.colaboradoresRelacionando = [];
  }

  alternarColaboradorRelacionado(usuarioId: number, evento: Event): void {
    const elemento = evento.currentTarget;
    if (!(elemento instanceof HTMLInputElement)) {
      return;
    }
    const selecionados = new Set(this.colaboradoresRelacionando);
    if (elemento.checked) {
      selecionados.add(usuarioId);
    } else {
      selecionados.delete(usuarioId);
    }
    this.colaboradoresRelacionando = [...selecionados];
  }

  salvarRelacionamento(): void {
    const treinamento = this.treinamentoRelacionando;
    if (!this.authService.isAdmin() || !treinamento || this.salvandoRelacionamento) {
      return;
    }
    this.salvandoRelacionamento = true;
    this.limparMensagens();
    this.treinamentoService
      .atualizarColaboradores(treinamento.id, this.colaboradoresRelacionando)
      .pipe(finalize(() => (this.salvandoRelacionamento = false)))
      .subscribe({
        next: (atualizado) => {
          this.treinamentos.update((lista) =>
            lista.map((item) => (item.id === atualizado.id ? atualizado : item)),
          );
          this.treinamentoRelacionando = null;
          this.colaboradoresRelacionando = [];
          this.mensagemSucesso = 'Colaboradores relacionados atualizados com sucesso.';
        },
        error: (erro: HttpErrorResponse) => this.definirErro(erro, 'atualizar os colaboradores'),
      });
  }

  excluirTreinamento(treinamento: Treinamento): void {
    if (
      !this.authService.isAdmin() ||
      this.salvando ||
      typeof window === 'undefined' ||
      !window.confirm(
        `Tem certeza que deseja excluir o treinamento "${treinamento.nome}"? Esta ação não pode ser desfeita.`,
      )
    ) {
      return;
    }
    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService.excluir(treinamento.id).subscribe({
      next: () => {
        this.treinamentos.update((lista) => lista.filter((item) => item.id !== treinamento.id));
        this.salvando = false;
        this.mensagemSucesso = 'Treinamento excluído com sucesso.';
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'excluir o treinamento'),
    });
  }

  alternarColaborador(usuarioId: number, evento: Event): void {
    const elemento = evento.currentTarget;
    if (!(elemento instanceof HTMLInputElement)) {
      return;
    }
    const selecionados = new Set(this.novoTreinamento.usuarioIds ?? []);
    if (elemento.checked) {
      selecionados.add(usuarioId);
    } else {
      selecionados.delete(usuarioId);
    }
    this.novoTreinamento.usuarioIds = [...selecionados];
  }

  alternarListaColaboradores(): void {
    this.colaboradoresAbertos = !this.colaboradoresAbertos;
  }

  fecharListaColaboradores(botao: HTMLButtonElement): void {
    this.colaboradoresAbertos = false;
    botao.focus();
  }

  sugerirValidadeNorma(): void {
    if (this.novoTreinamento.validade > 0) {
      return;
    }
    const norma = this.novoTreinamento.norma.replace(/\s/g, '').toUpperCase();
    if (norma === 'NR-10' || norma === 'NR10' || norma === 'NR-35' || norma === 'NR35') {
      this.novoTreinamento.validade = 24;
    } else if (norma === 'NR-33' || norma === 'NR33') {
      this.novoTreinamento.validade = 12;
    }
  }

  selecionarTreinamentoDaConclusao(id: number): void {
    const treinamento = this.treinamentos().find((item) => item.id === Number(id));
    if (treinamento) {
      this.conclusao.cargaHoraria = treinamento.cargaHoraria;
      this.conclusao.conteudoProgramatico = treinamento.descricao;
      const colaboradorAtivo = this.colaboradoresAtivos.some(
        (colaborador) => colaborador.id === Number(this.conclusao.usuarioId),
      );
      if (
        !colaboradorAtivo ||
        !(treinamento.usuarioIds ?? []).includes(Number(this.conclusao.usuarioId))
      ) {
        this.conclusao.usuarioId = 0;
      }
    } else {
      this.conclusao.usuarioId = 0;
    }
  }

  selecionarCertificado(evento: Event): void {
    const elemento = evento.currentTarget;
    if (!(elemento instanceof HTMLInputElement)) {
      return;
    }
    this.arquivoCertificado = elemento.files?.[0] ?? null;
  }

  registrarConclusao(formulario: NgForm): void {
    if (!this.authService.isAdmin() || this.salvando) {
      return;
    }
    if (
      this.conclusao.treinamentoId > 0 &&
      !this.colaboradoresRelacionadosAoTreinamento.some(
        (colaborador) => colaborador.id === Number(this.conclusao.usuarioId),
      )
    ) {
      formulario.control.markAllAsTouched();
      this.mensagemErro = 'Selecione um colaborador ativo relacionado ao treinamento.';
      return;
    }
    if (
      !this.arquivoCertificado ||
      formulario.invalid ||
      this.conclusao.treinamentoId <= 0 ||
      this.conclusao.usuarioId <= 0 ||
      this.conclusao.cargaHoraria < 1
    ) {
      formulario.control.markAllAsTouched();
      this.mensagemErro = this.arquivoCertificado
        ? 'Preencha todos os dados obrigatórios da conclusão.'
        : 'Anexe o certificado em PDF ou imagem para registrar a conclusão.';
      return;
    }
    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService.registrarConclusao(this.conclusao, this.arquivoCertificado).subscribe({
      next: () => {
        this.salvando = false;
        this.conclusao = this.conclusaoVazia();
        this.arquivoCertificado = null;
        if (typeof document !== 'undefined') {
          const seletor = document.getElementById('certificado');
          if (seletor instanceof HTMLInputElement) {
            seletor.value = '';
          }
        }
        formulario.resetForm(this.conclusao);
        this.carregarHistorico();
        this.mensagemSucesso =
          'Conclusão registrada. O vencimento foi calculado e o ciclo anterior preservado.';
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'registrar a conclusão'),
    });
  }

  iniciarRenovacao(registro: HistoricoTreinamento): void {
    this.conclusao = {
      treinamentoId: registro.treinamentoId,
      usuarioId: registro.usuarioId,
      dataConclusao: this.dataLocal(),
      cargaHoraria:
        this.treinamentos().find((item) => item.id === registro.treinamentoId)?.cargaHoraria ??
        registro.cargaHoraria,
      instrutor: '',
      conteudoProgramatico:
        this.treinamentos().find((item) => item.id === registro.treinamentoId)?.descricao ??
        registro.conteudoProgramatico,
    };
    this.arquivoCertificado = null;
    this.selecionarAba('certificados');
  }

  iniciarInvalidacao(id: number): void {
    this.cicloParaInvalidarId = id;
    this.motivoInvalidacao = '';
    this.limparMensagens();
  }

  cancelarInvalidacao(): void {
    this.cicloParaInvalidarId = null;
    this.motivoInvalidacao = '';
  }

  forcarReciclagem(formulario: NgForm): void {
    if (!this.authService.isAdmin() || this.cicloParaInvalidarId === null || this.salvando) {
      return;
    }
    if (formulario.invalid || !this.motivoInvalidacao.trim()) {
      formulario.control.markAllAsTouched();
      return;
    }
    const id = this.cicloParaInvalidarId;
    const registroInvalidado = this.historico().find((registro) => registro.id === id);
    this.salvando = true;
    this.treinamentoService.invalidarCiclo(id, this.motivoInvalidacao.trim()).subscribe({
      next: () => {
        this.salvando = false;
        this.cancelarInvalidacao();
        this.carregarHistorico();
        if (registroInvalidado) {
          this.iniciarRenovacao(registroInvalidado);
        }
        this.mensagemSucesso =
          'Certificado invalidado. Registre a nova conclusão para reiniciar o ciclo.';
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'invalidar o certificado'),
    });
  }

  abrirCertificado(registro: HistoricoTreinamento): void {
    this.treinamentoService.baixarCertificado(registro.id).subscribe({
      next: (arquivo) => {
        const url = URL.createObjectURL(arquivo);
        const link = document.createElement('a');
        link.href = url;
        link.download = registro.certificadoNome;
        link.click();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'baixar o certificado'),
    });
  }

  abrirRegraGeral(treinamento: Treinamento): void {
    this.abaAtiva = 'validades';
    const existente = this.parametros().find(
      (parametro) => parametro.treinamentoId === treinamento.id && !parametro.cargo,
    );
    this.parametroEditandoId = existente?.id ?? null;
    this.parametroForm = {
      treinamentoId: treinamento.id,
      cargo: '',
      validadeMeses: existente?.validadeMeses ?? treinamento.validade,
      diasAntecedenciaAlerta: existente?.diasAntecedenciaAlerta ?? 60,
    };
  }

  novaRegraPorCargo(): void {
    this.parametroEditandoId = null;
    this.parametroForm = {
      treinamentoId: this.treinamentos()[0]?.id ?? 0,
      cargo: '',
      validadeMeses: 12,
      diasAntecedenciaAlerta: 60,
    };
  }

  editarParametro(parametro: ParametroTreinamento): void {
    this.parametroEditandoId = parametro.id;
    this.parametroForm = {
      treinamentoId: parametro.treinamentoId,
      cargo: parametro.cargo ?? '',
      validadeMeses: parametro.validadeMeses,
      diasAntecedenciaAlerta: parametro.diasAntecedenciaAlerta,
    };
  }

  salvarParametro(formulario: NgForm): void {
    if (!this.authService.isAdmin() || this.salvando) {
      return;
    }
    if (formulario.invalid || this.parametroForm.treinamentoId <= 0) {
      formulario.control.markAllAsTouched();
      this.mensagemErro = 'Selecione um treinamento e informe uma validade e antecedência válidas.';
      return;
    }
    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService
      .salvarParametro(
        this.parametroForm.treinamentoId,
        {
          cargo: this.parametroForm.cargo.trim() || null,
          validadeMeses: Number(this.parametroForm.validadeMeses),
          diasAntecedenciaAlerta: Number(this.parametroForm.diasAntecedenciaAlerta),
        },
        this.parametroEditandoId ?? undefined,
      )
      .subscribe({
        next: (parametro) => {
          this.parametros.update((lista) => [
            ...lista.filter((item) => item.id !== parametro.id),
            parametro,
          ]);
          this.parametroEditandoId = parametro.id;
          this.parametroForm = {
            treinamentoId: parametro.treinamentoId,
            cargo: parametro.cargo ?? '',
            validadeMeses: parametro.validadeMeses,
            diasAntecedenciaAlerta: parametro.diasAntecedenciaAlerta,
          };
          this.mensagemSucesso = 'Regra de validade salva.';
          this.salvando = false;
        },
        error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'salvar a regra de validade'),
      });
  }

  excluirParametro(parametro: ParametroTreinamento): void {
    if (
      !this.authService.isAdmin() ||
      typeof window === 'undefined' ||
      !window.confirm(
        `Excluir a regra de ${parametro.norma} para ${parametro.cargo || 'todos os cargos'}? Os certificados já registrados manterão a validade aplicada no histórico.`,
      )
    ) {
      return;
    }

    this.salvando = true;
    this.limparMensagens();
    this.treinamentoService.excluirParametro(parametro.treinamentoId, parametro.id).subscribe({
      next: () => {
        this.parametros.update((lista) => lista.filter((item) => item.id !== parametro.id));
        if (this.parametroEditandoId === parametro.id) {
          this.parametroEditandoId = null;
        }
        this.salvando = false;
        this.mensagemSucesso =
          'Regra excluída. Certificados já registrados mantêm a validade aplicada.';
      },
      error: (erro: HttpErrorResponse) => this.finalizarErro(erro, 'excluir a regra de validade'),
    });
  }

  statusLabel(status: StatusHistoricoTreinamento): string {
    const labels: Record<StatusHistoricoTreinamento, string> = {
      VALIDO: 'Válido',
      ALERTA: 'Em alerta / reciclagem',
      VENCIDO: 'Vencido',
      INVALIDADO: 'Invalidado',
      SUBSTITUIDO: 'Ciclo anterior',
    };
    return labels[status];
  }

  formatarData(data: string | null): string {
    if (!data) {
      return '—';
    }
    const [ano, mes, dia] = data.split('-');
    return `${dia}/${mes}/${ano}`;
  }

  private carregarTreinamentos(): void {
    this.treinamentoService.listar().subscribe({
      next: (dados) => this.treinamentos.set(dados),
      error: (erro: HttpErrorResponse) => this.definirErro(erro, 'carregar os treinamentos'),
    });
  }

  private carregarHistorico(): void {
    this.treinamentoService.listarHistorico().subscribe({
      next: (dados) => {
        this.historico.set(dados);
        this.historicoCarregando = false;
        this.historicoErro = false;
      },
      error: (erro: HttpErrorResponse) => {
        this.historicoCarregando = false;
        this.historicoErro = true;
        this.definirErro(erro, 'carregar certificados e validades');
      },
    });
  }

  private carregarParametros(): void {
    this.treinamentoService.listarParametros().subscribe({
      next: (dados) => this.parametros.set(dados),
      error: (erro: HttpErrorResponse) => this.definirErro(erro, 'carregar as regras de validade'),
    });
  }

  private carregarColaboradores(): void {
    this.usuarioApiService.listar().subscribe({
      next: (usuarios) =>
        this.colaboradores.set(usuarios.filter((usuario) => usuario.perfil === 'colaborador')),
      error: (erro: HttpErrorResponse) => this.definirErro(erro, 'carregar os colaboradores'),
    });
  }

  private criarTreinamentoVazio(): Treinamento {
    return {
      id: 0,
      nome: '',
      norma: '',
      descricao: '',
      cargaHoraria: 0,
      validade: 0,
      participantes: 0,
      status: 'Ativo',
      usuarioIds: [],
    };
  }

  private conclusaoVazia(): RegistroConclusaoTreinamento {
    return {
      treinamentoId: 0,
      usuarioId: 0,
      dataConclusao: this.dataLocal(),
      cargaHoraria: 0,
      instrutor: '',
      conteudoProgramatico: '',
    };
  }

  private dataLocal(): string {
    const partes = new Intl.DateTimeFormat('en-US', {
      timeZone: 'America/Sao_Paulo',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).formatToParts(new Date());
    const ano = partes.find((parte) => parte.type === 'year')?.value;
    const mes = partes.find((parte) => parte.type === 'month')?.value;
    const dia = partes.find((parte) => parte.type === 'day')?.value;
    if (!ano || !mes || !dia) {
      throw new Error('Não foi possível determinar a data atual de São Paulo.');
    }
    return `${ano}-${mes}-${dia}`;
  }

  private obterDadosTreinamento(): TreinamentoRequest {
    const { id: _id, ...dados } = this.novoTreinamento;
    return { ...dados, usuarioIds: this.novoTreinamento.usuarioIds ?? [] };
  }

  private finalizarErro(erro: HttpErrorResponse, acao: string): void {
    this.definirErro(erro, acao);
    this.salvando = false;
  }

  private definirErro(erro: HttpErrorResponse, acao: string): void {
    if (erro.status === 401) {
      this.mensagemErro = 'Sua sessão expirou ou é inválida. Entre novamente e tente outra vez.';
    } else if (erro.status === 403) {
      this.mensagemErro = 'Sua conta não tem permissão para executar esta ação.';
    } else if (erro.status === 413) {
      this.mensagemErro = 'O certificado excede o limite de 10 MB.';
    } else if (erro.status === 0) {
      this.mensagemErro = 'Não foi possível conectar à API de treinamentos.';
    } else if (erro.status === 400) {
      this.mensagemErro =
        erro.error?.detail ??
        erro.error?.message ??
        `A API rejeitou os dados ao ${acao}. Confira os campos e o arquivo anexado.`;
    } else if (erro.status === 409) {
      this.mensagemErro =
        erro.error?.detail ??
        `Não foi possível ${acao} porque o treinamento possui registros relacionados que precisam ser preservados.`;
    } else {
      this.mensagemErro = `Não foi possível ${acao} (HTTP ${erro.status}).`;
    }
  }

  private limparMensagens(): void {
    this.mensagemErro = null;
    this.mensagemSucesso = null;
  }
}
