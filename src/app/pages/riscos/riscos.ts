import { HttpErrorResponse } from '@angular/common/http';
import { CommonModule } from '@angular/common';
import { ChangeDetectorRef, Component, DestroyRef, OnInit, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { ActivatedRoute } from '@angular/router';
import { FormsModule } from '@angular/forms';
import {
  NivelRiscoApi,
  RiscoColaboradorApi,
  RiscoApi,
  RiscoApiService,
  RiscoRequestApi,
  SituacaoRiscoApi,
} from '../../services/risco-api.service';

type NivelRiscoUi = 'Alto' | 'Médio' | 'Baixo';
type SituacaoRiscoUi = 'Ativo' | 'Inativo';

interface Risco {
  id: number;
  setor: string;
  risco: string;
  nivel: NivelRiscoUi;
  situacao: SituacaoRiscoUi;
  icone: string;
}

interface FormularioRisco {
  setor: string;
  risco: string;
  nivel: NivelRiscoUi;
  situacao: SituacaoRiscoUi;
}

const nivelParaApi: Record<NivelRiscoUi, NivelRiscoApi> = {
  Alto: 'ALTO',
  Médio: 'MEDIO',
  Baixo: 'BAIXO',
};

const nivelDaApi: Record<NivelRiscoApi, NivelRiscoUi> = {
  ALTO: 'Alto',
  MEDIO: 'Médio',
  BAIXO: 'Baixo',
};

const situacaoParaApi: Record<SituacaoRiscoUi, SituacaoRiscoApi> = {
  Ativo: 'ATIVO',
  Inativo: 'INATIVO',
};

const situacaoDaApi: Record<SituacaoRiscoApi, SituacaoRiscoUi> = {
  ATIVO: 'Ativo',
  INATIVO: 'Inativo',
};

@Component({
  selector: 'app-riscos',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './riscos.html',
  styleUrl: './riscos.scss',
})
export class Riscos implements OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);
  busca = '';
  nivelFiltro: 'Todos' | NivelRiscoUi = 'Todos';
  situacaoFiltro: 'Todos' | SituacaoRiscoUi = 'Todos';

  readonly niveis = ['Todos', 'Alto', 'Médio', 'Baixo'];
  readonly situacoes = ['Todos', 'Ativo', 'Inativo'];

  private readonly riscosCarregados = signal<Risco[]>([]);
  private readonly catalogoRiscos = signal<Risco[]>([]);
  private readonly consultaEmAndamento = signal(true);

  get riscos(): Risco[] {
    return this.riscosCarregados();
  }
  set riscos(valor: Risco[]) {
    this.riscosCarregados.set(valor);
  }
  private get todosRiscos(): Risco[] {
    return this.catalogoRiscos();
  }
  private set todosRiscos(valor: Risco[]) {
    this.catalogoRiscos.set(valor);
  }
  get carregando(): boolean {
    return this.consultaEmAndamento();
  }
  set carregando(valor: boolean) {
    this.consultaEmAndamento.set(valor);
  }
  salvando = false;
  mensagemErro = '';
  mensagemSucesso = '';
  formularioAberto = false;
  editandoId: number | null = null;
  riscoVisualizado: Risco | null = null;
  colaboradoresDoRisco: RiscoColaboradorApi[] = [];
  carregandoColaboradoresDoRisco = false;
  erroColaboradoresDoRisco = '';
  formulario = this.novoFormulario();

  constructor(
    private riscoApi: RiscoApiService,
    private changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void {
    this.route.queryParamMap.pipe(takeUntilDestroyed(this.destroyRef)).subscribe((params) => {
      const altoAtivo = params.get('nivel') === 'ALTO' && params.get('situacao') === 'ATIVO';
      this.nivelFiltro = altoAtivo ? 'Alto' : 'Todos';
      this.situacaoFiltro = altoAtivo ? 'Ativo' : 'Todos';
      this.carregarTodos();
    });
  }

  get totalRiscos(): number {
    return this.todosRiscos.length;
  }

  get totalAltos(): number {
    return this.todosRiscos.filter((risco) => risco.nivel === 'Alto').length;
  }

  get totalMedios(): number {
    return this.todosRiscos.filter((risco) => risco.nivel === 'Médio').length;
  }

  get totalBaixos(): number {
    return this.todosRiscos.filter((risco) => risco.nivel === 'Baixo').length;
  }

  novoRisco(): void {
    this.formulario = this.novoFormulario();
    this.editandoId = null;
    this.riscoVisualizado = null;
    this.limparColaboradoresDoRisco();
    this.formularioAberto = true;
    this.limparMensagens();
  }

  editarRisco(risco: Risco): void {
    this.formulario = {
      setor: risco.setor,
      risco: risco.risco,
      nivel: risco.nivel,
      situacao: risco.situacao,
    };
    this.editandoId = risco.id;
    this.riscoVisualizado = null;
    this.limparColaboradoresDoRisco();
    this.formularioAberto = true;
    this.limparMensagens();
  }

  cancelarEdicao(): void {
    this.formularioAberto = false;
    this.editandoId = null;
    this.formulario = this.novoFormulario();
    this.limparMensagens();
  }

  salvarRisco(): void {
    if (this.salvando) {
      return;
    }

    this.salvando = true;
    this.limparMensagens();
    const dados: RiscoRequestApi = {
      setor: this.formulario.setor.trim(),
      risco: this.formulario.risco.trim(),
      nivel: nivelParaApi[this.formulario.nivel],
      situacao: situacaoParaApi[this.formulario.situacao],
      icone: null,
    };
    const requisicao =
      this.editandoId === null
        ? this.riscoApi.criar(dados)
        : this.riscoApi.atualizar(this.editandoId, dados);

    requisicao.subscribe({
      next: (resposta) => {
        const risco = this.adaptar(resposta);
        this.atualizarResumo(risco);
        this.formularioAberto = false;
        this.editandoId = null;
        this.salvando = false;
        this.filtrar();
        this.mensagemSucesso = 'Risco salvo com sucesso.';
        this.changeDetector.markForCheck();
      },
      error: (erro: HttpErrorResponse) => {
        this.mensagemErro = this.mensagemDaApi(erro, 'Não foi possível salvar o risco');
        this.salvando = false;
        this.changeDetector.markForCheck();
      },
    });
  }

  verRisco(risco: Risco): void {
    this.limparMensagens();
    this.riscoVisualizado = risco;
    this.formularioAberto = false;
    this.colaboradoresDoRisco = [];
    this.carregandoColaboradoresDoRisco = true;
    this.erroColaboradoresDoRisco = '';
    this.riscoApi
      .listarColaboradoresAssociados(risco.id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (colaboradores) => {
          if (this.riscoVisualizado?.id !== risco.id) return;
          this.colaboradoresDoRisco = colaboradores;
          this.carregandoColaboradoresDoRisco = false;
          this.changeDetector.markForCheck();
        },
        error: (erro: HttpErrorResponse) => {
          if (this.riscoVisualizado?.id !== risco.id) return;
          this.carregandoColaboradoresDoRisco = false;
          this.erroColaboradoresDoRisco =
            erro.status === 0
              ? 'Não foi possível conectar à API para consultar os colaboradores.'
              : `Não foi possível carregar os colaboradores relacionados (HTTP ${erro.status}).`;
          this.changeDetector.markForCheck();
        },
      });
  }

  fecharVisualizacao(): void {
    this.riscoVisualizado = null;
    this.limparColaboradoresDoRisco();
  }

  alternarSituacao(risco: Risco): void {
    const dados: RiscoRequestApi = {
      setor: risco.setor,
      risco: risco.risco,
      nivel: nivelParaApi[risco.nivel],
      situacao: risco.situacao === 'Ativo' ? 'INATIVO' : 'ATIVO',
      icone: null,
    };
    this.limparMensagens();
    this.riscoApi.atualizar(risco.id, dados).subscribe({
      next: (resposta) => {
        this.atualizarResumo(this.adaptar(resposta));
        this.filtrar();
        this.mensagemSucesso = `Risco ${resposta.situacao === 'ATIVO' ? 'ativado' : 'desativado'} com sucesso.`;
        this.changeDetector.markForCheck();
      },
      error: (erro: HttpErrorResponse) => {
        this.mensagemErro = this.mensagemDaApi(
          erro,
          'Não foi possível alterar a situação do risco',
        );
        this.changeDetector.markForCheck();
      },
    });
  }

  filtrar(): void {
    this.limparMensagens();
    this.carregando = true;
    this.riscoApi
      .listar({
        busca: this.busca.trim() || undefined,
        nivel: this.nivelFiltro === 'Todos' ? undefined : nivelParaApi[this.nivelFiltro],
        situacao:
          this.situacaoFiltro === 'Todos' ? undefined : situacaoParaApi[this.situacaoFiltro],
      })
      .subscribe({
        next: (riscos) => {
          this.riscos = riscos.map((risco) => this.adaptar(risco));
          this.carregando = false;
          this.changeDetector.markForCheck();
        },
        error: (erro: HttpErrorResponse) => {
          this.mensagemErro = this.mensagemDaApi(erro, 'Não foi possível carregar os riscos');
          this.carregando = false;
          this.changeDetector.markForCheck();
        },
      });
  }

  limpar(): void {
    this.busca = '';
    this.nivelFiltro = 'Todos';
    this.situacaoFiltro = 'Todos';
    this.filtrar();
  }

  private carregarTodos(): void {
    this.carregando = true;
    this.riscoApi.listar().subscribe({
      next: (riscos) => {
        this.todosRiscos = riscos.map((risco) => this.adaptar(risco));
        if (this.nivelFiltro !== 'Todos' || this.situacaoFiltro !== 'Todos') {
          this.filtrar();
        } else {
          this.riscos = [...this.todosRiscos];
          this.carregando = false;
          this.changeDetector.markForCheck();
        }
      },
      error: (erro: HttpErrorResponse) => {
        this.mensagemErro = this.mensagemDaApi(erro, 'Não foi possível carregar os riscos');
        this.carregando = false;
        this.changeDetector.markForCheck();
      },
    });
  }

  private adaptar(risco: RiscoApi): Risco {
    return {
      id: risco.id,
      setor: risco.setor,
      risco: risco.risco,
      nivel: nivelDaApi[risco.nivel],
      situacao: situacaoDaApi[risco.situacao],
      icone: this.iconePorNivel(nivelDaApi[risco.nivel]),
    };
  }

  iconePorNivel(nivel: NivelRiscoUi): string {
    const icones: Record<NivelRiscoUi, string> = {
      Alto: 'bi-shield-exclamation',
      Médio: 'bi-exclamation-triangle',
      Baixo: 'bi-shield-check',
    };
    return icones[nivel];
  }

  private atualizarResumo(risco: Risco): void {
    const indice = this.todosRiscos.findIndex((item) => item.id === risco.id);
    if (indice === -1) {
      this.todosRiscos = [...this.todosRiscos, risco];
      return;
    }
    this.todosRiscos = this.todosRiscos.map((item) => (item.id === risco.id ? risco : item));
  }

  private novoFormulario(): FormularioRisco {
    return {
      setor: '',
      risco: '',
      nivel: 'Médio',
      situacao: 'Ativo',
    };
  }

  private limparMensagens(): void {
    this.mensagemErro = '';
    this.mensagemSucesso = '';
  }

  private limparColaboradoresDoRisco(): void {
    this.colaboradoresDoRisco = [];
    this.carregandoColaboradoresDoRisco = false;
    this.erroColaboradoresDoRisco = '';
  }

  private mensagemDaApi(erro: HttpErrorResponse, contexto: string): string {
    if (erro.status === 0) {
      return `${contexto}: API indisponível em https://crisantemos.onrender.com`;
    }
    if (erro.status === 401) {
      return `${contexto}: sessão expirada. Entre novamente.`;
    }
    if (erro.status === 403) {
      return `${contexto}: somente administradores podem gerenciar riscos.`;
    }
    return `${contexto} (HTTP ${erro.status}).`;
  }
}
