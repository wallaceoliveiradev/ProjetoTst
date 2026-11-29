import { ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { EpisApiService, EntregaEpiApi, EpiCatalogoApi } from '../../services/epis-api.service';

interface UnidadeEpiColaborador {
  chave: string;
  itemId: number | null;
  nome: string;
  quantidade: number;
  quantidadeDevolvida: number;
  dataEntrega: string;
  dataValidade: string;
  ca: string;
}

interface MeuEpiCard {
  nome: string;
  quantidade: number;
  validade: string;
  invalido: boolean;
  unidades: UnidadeEpiColaborador[];
}

@Component({
  selector: 'app-meus-epis',
  standalone: true,
  imports: [FormsModule, RouterLink],
  templateUrl: './meus-epis.html',
  styleUrl: './meus-epis.scss',
})
export class MeusEpis implements OnInit {
  private readonly api = inject(EpisApiService);
  private readonly changeDetector = inject(ChangeDetectorRef);

  aba = 'meus';
  catalogo: EpiCatalogoApi[] = [];
  historico: EntregaEpiApi[] = [];
  carregandoCatalogo = false;
  carregandoEntregas = false;
  erro = '';
  mensagem = '';
  epiSelecionado: MeuEpiCard | null = null;
  quantidadesParaDevolver: Record<string, number> = {};
  devolvendo = false;
  form = { nome: '', quantidade: 1, motivo: '' };

  ngOnInit(): void {
    this.carregarCatalogo();
    this.carregarMinhasEntregas();
  }

  carregarCatalogo(): void {
    this.carregandoCatalogo = true;
    this.api.listarCatalogoColaborador().subscribe({
      next: (epis) => {
        this.catalogo = epis;
        this.carregandoCatalogo = false;
        this.changeDetector.markForCheck();
      },
      error: (erro: unknown) => {
        console.error('Não foi possível carregar o catálogo de EPIs.', erro);
        this.erro = this.mensagemErroApi(erro, 'Não foi possível carregar os EPIs cadastrados no sistema.');
        this.carregandoCatalogo = false;
        this.changeDetector.markForCheck();
      },
    });
  }

  carregarMinhasEntregas(): void {
    this.carregandoEntregas = true;
    this.api.listarMinhasEntregas().subscribe({
      next: (entregas) => {
        this.historico = entregas;
        this.carregandoEntregas = false;
        this.changeDetector.markForCheck();
      },
      error: (erro: unknown) => {
        console.error('Não foi possível carregar as entregas do colaborador.', erro);
        this.erro = this.mensagemErroApi(erro, 'Não foi possível carregar seus EPIs recebidos.');
        this.carregandoEntregas = false;
        this.changeDetector.markForCheck();
      },
    });
  }

  get meusEpis(): MeuEpiCard[] {
    const porNome = new Map<string, MeuEpiCard>();
    for (const entrega of this.historico) {
      for (const unidade of this.alocacoes(entrega)) {
        const atual = porNome.get(unidade.nome) ?? {
          nome: unidade.nome,
          quantidade: 0,
          validade: '',
          invalido: false,
          unidades: [],
        };
        atual.unidades.push(unidade);
        const emPosse = this.quantidadeEmPosse(unidade);
        atual.quantidade += emPosse;
        if (emPosse > 0) {
          if (!atual.validade || (unidade.dataValidade && unidade.dataValidade < atual.validade)) {
            atual.validade = unidade.dataValidade;
          }
          if (this.statusUnidade(unidade) === 'Inválido') {
            atual.invalido = true;
          }
        }
        porNome.set(unidade.nome, atual);
      }
    }
    return [...porNome.values()].filter((epi) => epi.quantidade > 0);
  }

  alocacoes(entrega: EntregaEpiApi): UnidadeEpiColaborador[] {
    const itens = this.itens(entrega);
    if (entrega.remessas?.length) {
      return entrega.remessas.map((remessa, indice) => ({
        chave: `${entrega.id}-${remessa.itemId ?? remessa.remessaId}-${indice}`,
        itemId: remessa.itemId ?? null,
        nome: remessa.nome?.trim() || itens[indice]?.nome || entrega.epi,
        quantidade: remessa.quantidade,
        quantidadeDevolvida: Math.min(
          remessa.quantidade,
          Math.max(0, remessa.quantidadeDevolvida ?? 0),
        ),
        dataEntrega: entrega.dataEntrega,
        dataValidade: remessa.dataValidade || entrega.dataValidade || '',
        ca: remessa.ca || entrega.ca || '',
      }));
    }
    return itens.map((item, indice) => ({
      chave: `${entrega.id}-legado-${indice}`,
      itemId: null,
      nome: item.nome,
      quantidade: item.quantidade,
      quantidadeDevolvida: 0,
      dataEntrega: entrega.dataEntrega,
      dataValidade: entrega.dataValidade ?? '',
      ca: entrega.ca ?? '',
    }));
  }

  itens(entrega: EntregaEpiApi): Array<{ nome: string; quantidade: number }> {
    return entrega.itens?.length
      ? entrega.itens
      : entrega.epi
        ? [{ nome: entrega.epi, quantidade: entrega.quantidade }]
        : [];
  }

  quantidadeEmPosse(unidade: UnidadeEpiColaborador): number {
    return Math.max(0, unidade.quantidade - unidade.quantidadeDevolvida);
  }

  statusUnidade(unidade: UnidadeEpiColaborador): string {
    const emPosse = this.quantidadeEmPosse(unidade);
    if (emPosse === 0 && unidade.quantidade > 0) return 'Devolvido';
    if (this.diasRestantes(unidade.dataValidade) < 0) return 'Inválido';
    if (unidade.quantidadeDevolvida > 0) return 'Parcialmente devolvido';
    const dias = this.diasRestantes(unidade.dataValidade);
    return dias <= 30 ? 'Próximo do vencimento' : 'Válido';
  }

  descricaoStatusUnidade(unidade: UnidadeEpiColaborador): string {
    if (unidade.quantidadeDevolvida > 0 && this.quantidadeEmPosse(unidade) > 0) {
      return `Devolvido: ${unidade.quantidadeDevolvida} de ${unidade.quantidade} · Em posse: ${this.quantidadeEmPosse(unidade)}`;
    }
    return this.statusUnidade(unidade);
  }

  abrirDetalhesEpi(epi: MeuEpiCard): void {
    this.epiSelecionado = epi;
    this.quantidadesParaDevolver = {};
    this.erro = '';
    this.mensagem = '';
  }

  fecharDetalhesEpi(): void {
    if (this.devolvendo) return;
    this.epiSelecionado = null;
    this.quantidadesParaDevolver = {};
  }

  atualizarQuantidadeDevolucao(chave: string, valor: number | string): void {
    const quantidade = Number(valor);
    const limite = this.epiSelecionado?.unidades.find((unidade) => unidade.chave === chave);
    const maximo = limite ? this.quantidadeEmPosse(limite) : Number.POSITIVE_INFINITY;
    this.quantidadesParaDevolver[chave] = Number.isInteger(quantidade) && quantidade > 0
      ? Math.min(quantidade, maximo)
      : 0;
  }

  get podeRegistrarDevolucao(): boolean {
    return Object.values(this.quantidadesParaDevolver).some((quantidade) => quantidade > 0);
  }

  devolverEpi(): void {
    if (!this.epiSelecionado || this.devolvendo) return;
    const itens = this.epiSelecionado.unidades
      .filter((unidade) => unidade.itemId !== null && (this.quantidadesParaDevolver[unidade.chave] ?? 0) > 0)
      .map((unidade) => ({
        itemId: unidade.itemId as number,
        quantidade: this.quantidadesParaDevolver[unidade.chave],
      }));
    if (itens.length === 0) return;

    this.devolvendo = true;
    this.erro = '';
    this.api.devolverMinhasUnidades(itens).subscribe({
      next: () => {
        this.devolvendo = false;
        this.epiSelecionado = null;
        this.quantidadesParaDevolver = {};
        this.mensagem = 'Devolução registrada com sucesso.';
        this.carregarMinhasEntregas();
      },
      error: (erro: unknown) => {
        console.error('Não foi possível registrar a devolução do EPI.', erro);
        this.devolvendo = false;
        this.erro = 'Não foi possível registrar a devolução. Atualize a página e tente novamente.';
        this.changeDetector.markForCheck();
      },
    });
  }

  solicitarReposicao(epi: MeuEpiCard): void {
    const quantidadeInvalida = epi.unidades
      .filter((unidade) => this.statusUnidade(unidade) === 'Inválido')
      .reduce((total, unidade) => total + this.quantidadeEmPosse(unidade), 0);
    this.form = {
      nome: epi.nome,
      quantidade: Math.max(1, quantidadeInvalida),
      motivo: 'Substituição de EPI com validade vencida.',
    };
    this.epiSelecionado = null;
    this.aba = 'solicitar';
    this.erro = '';
    this.mensagem = '';
  }

  data(valor: string | null | undefined): string {
    if (!valor) return '—';
    const partes = valor.slice(0, 10).split('-');
    return partes.length === 3 ? `${partes[2]}/${partes[1]}/${partes[0]}` : valor;
  }

  private diasRestantes(dataValidade: string): number {
    if (!dataValidade) return Number.POSITIVE_INFINITY;
    const data = new Date(`${dataValidade.slice(0, 10)}T00:00:00`);
    if (Number.isNaN(data.getTime())) return Number.POSITIVE_INFINITY;
    const hoje = new Date();
    hoje.setHours(0, 0, 0, 0);
    return Math.ceil((data.getTime() - hoje.getTime()) / (1000 * 60 * 60 * 24));
  }

  private mensagemErroApi(erro: unknown, padrao: string): string {
    if (!(erro instanceof HttpErrorResponse)) return padrao;
    if (erro.status === 0) return 'Não foi possível conectar à API de EPIs. Verifique a conexão.';
    if (erro.status === 401) return 'Sua sessão expirou. Entre novamente para carregar os EPIs.';
    if (erro.status === 403) return 'Seu perfil não tem permissão para acessar estas informações.';
    return `${padrao} (HTTP ${erro.status}).`;
  }

  solicitar(): void {
    this.erro = '';
    this.mensagem = '';
    if (
      !this.form.nome ||
      !Number.isInteger(Number(this.form.quantidade)) ||
      Number(this.form.quantidade) < 1 ||
      !this.form.motivo.trim()
    ) {
      this.erro = 'Informe o EPI, uma quantidade válida e o motivo da solicitação.';
      return;
    }
    this.api.enviarSolicitacaoEpi({
      tipo: 'SOLICITACAO',
      epi: this.form.nome,
      quantidade: Number(this.form.quantidade),
      motivo: this.form.motivo.trim(),
    }).subscribe({
      next: () => {
        this.mensagem = 'Solicitação enviada. O administrador foi informado.';
        this.form = { nome: '', quantidade: 1, motivo: '' };
        this.changeDetector.markForCheck();
      },
      error: (erro: unknown) => {
        console.error('Não foi possível enviar a solicitação de EPI.', erro);
        this.erro = 'Não foi possível enviar a solicitação. Tente novamente.';
        this.changeDetector.markForCheck();
      },
    });
  }
}
