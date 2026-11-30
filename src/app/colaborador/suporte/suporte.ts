import { DatePipe } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { TimeoutError, defaultIfEmpty, finalize, timeout } from 'rxjs';
import {
  MensagemSuporte,
  SuporteApiService,
  TipoSuporte,
} from '../../services/suporte-api.service';
import { AuthService } from '../../services/auth.service';

@Component({
  selector: 'app-suporte',
  standalone: true,
  imports: [DatePipe, FormsModule, RouterLink],
  templateUrl: './suporte.html',
  styleUrl: './suporte.scss',
})
export class Suporte implements OnInit {
  readonly authService = inject(AuthService);
  private readonly suporteApi = inject(SuporteApiService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);

  readonly tipos: { valor: TipoSuporte; label: string }[] = [
    { valor: 'RISCOS', label: 'Riscos' },
    { valor: 'EPIS', label: 'EPIs' },
    { valor: 'TREINAMENTOS', label: 'Treinamentos' },
    { valor: 'CERTIFICADOS', label: 'Certificados' },
  ];

  tipo: TipoSuporte = 'RISCOS';
  mensagem = '';
  mensagens: MensagemSuporte[] = [];
  mensagemSelecionada: MensagemSuporte | null = null;
  carregando = false;
  enviando = false;
  erro = '';
  sucesso = '';
  confirmarExclusaoId: number | null = null;
  private mensagemIdSolicitada: number | null = null;

  ngOnInit(): void {
    if (!this.authService.isAdmin()) return;

    this.route.queryParamMap.subscribe((params) => {
      const id = Number(params.get('mensagem'));
      this.mensagemIdSolicitada = Number.isInteger(id) && id > 0 ? id : null;
      this.sincronizarMensagemSelecionada();
    });
    this.carregarMensagens();
  }

  enviar(): void {
    this.erro = '';
    this.sucesso = '';
    const texto = this.mensagem.trim();
    if (!texto) {
      this.erro = 'Escreva uma mensagem antes de enviar.';
      return;
    }

    this.enviando = true;
    this.suporteApi.enviar(this.tipo, texto).subscribe({
      next: () => {
        this.enviando = false;
        this.mensagem = '';
        this.sucesso = 'Mensagem enviada ao administrador.';
      },
      error: () => {
        this.enviando = false;
        this.erro = 'Não foi possível enviar sua mensagem. Tente novamente.';
      },
    });
  }

  carregarMensagens(): void {
    if (this.carregando) return;

    this.carregando = true;
    this.erro = '';
    this.suporteApi
      .listarParaAdmin()
      .pipe(
        // O servidor hospedado pode demorar para iniciar, mas a tela não deve
        // permanecer carregando indefinidamente se a API não responder.
        timeout({ first: 120_000 }),
        defaultIfEmpty([] as MensagemSuporte[]),
        finalize(() => (this.carregando = false)),
      )
      .subscribe({
        next: (mensagens) => {
          this.mensagens = Array.isArray(mensagens) ? mensagens : [];
          this.sincronizarMensagemSelecionada();
        },
        error: (erro: HttpErrorResponse | TimeoutError) => {
          this.erro = this.descreverErroDeCarregamento(erro);
        },
      });
  }

  private descreverErroDeCarregamento(erro: HttpErrorResponse | TimeoutError): string {
    if (erro instanceof TimeoutError) {
      return 'O servidor de suporte não respondeu em 2 minutos. Tente carregar as mensagens novamente.';
    }
    if (erro.status === 0) {
      return 'Não foi possível conectar à API de suporte. Verifique sua conexão e tente novamente.';
    }
    if (erro.status === 401) {
      return 'Sua sessão expirou. Entre novamente para consultar as mensagens de suporte.';
    }
    if (erro.status === 403) {
      return 'Sua conta não tem permissão para consultar as mensagens de suporte.';
    }
    return `Não foi possível carregar as mensagens de suporte (HTTP ${erro.status}). Tente novamente.`;
  }

  abrirMensagem(mensagem: MensagemSuporte): void {
    this.mensagemSelecionada = mensagem;
    this.confirmarExclusaoId = null;
    this.router.navigate([], {
      relativeTo: this.route,
      queryParams: { mensagem: mensagem.id },
      queryParamsHandling: 'merge',
    });
  }

  marcarComoVisualizada(mensagem: MensagemSuporte): void {
    if (mensagem.visualizada) return;
    this.suporteApi.marcarComoVisualizada(mensagem.id).subscribe({
      next: (atualizada) => {
        this.atualizarMensagem(atualizada);
        this.sucesso = 'Mensagem marcada como visualizada.';
      },
      error: () => (this.erro = 'Não foi possível atualizar esta mensagem.'),
    });
  }

  excluir(mensagem: MensagemSuporte): void {
    if (this.confirmarExclusaoId !== mensagem.id) {
      this.confirmarExclusaoId = mensagem.id;
      return;
    }
    this.suporteApi.excluir(mensagem.id).subscribe({
      next: () => {
        this.mensagens = this.mensagens.filter((item) => item.id !== mensagem.id);
        this.mensagemSelecionada = null;
        this.confirmarExclusaoId = null;
        this.sucesso = 'Mensagem excluída.';
        this.router.navigate([], {
          relativeTo: this.route,
          queryParams: { mensagem: null },
          queryParamsHandling: 'merge',
        });
      },
      error: () => {
        this.confirmarExclusaoId = null;
        this.erro = 'Não foi possível excluir esta mensagem.';
      },
    });
  }

  tipoLabel(tipo: TipoSuporte): string {
    return this.tipos.find((item) => item.valor === tipo)?.label ?? tipo;
  }

  private sincronizarMensagemSelecionada(): void {
    if (!this.mensagemIdSolicitada) return;
    this.mensagemSelecionada =
      this.mensagens.find((item) => item.id === this.mensagemIdSolicitada) ?? null;
  }

  private atualizarMensagem(atualizada: MensagemSuporte): void {
    this.mensagens = this.mensagens.map((item) => (item.id === atualizada.id ? atualizada : item));
    if (this.mensagemSelecionada?.id === atualizada.id) {
      this.mensagemSelecionada = atualizada;
    }
  }
}
