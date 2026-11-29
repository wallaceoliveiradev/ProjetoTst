import { Component, OnInit, inject } from '@angular/core';
import { DatePipe, isPlatformBrowser } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { PLATFORM_ID } from '@angular/core';
import { RouterLink } from '@angular/router';
import { TimeoutError, finalize, timeout } from 'rxjs';
import { RiscoApiService, RiscoUsuarioApi } from '../../services/risco-api.service';

@Component({
  selector: 'app-riscos-colaborador',
  standalone: true,
  imports: [DatePipe, RouterLink],
  templateUrl: './riscos-colaborador.html',
  styleUrl: './riscos-colaborador.scss',
})
export class RiscosColaborador implements OnInit {
  private readonly riscosApi = inject(RiscoApiService);
  private readonly plataformaId = inject(PLATFORM_ID);

  riscosAssociados: RiscoUsuarioApi[] = [];
  riscosCarregando = true;
  erroAoCarregar = false;
  mensagemErro: string | null = null;

  ngOnInit(): void {
    // A autenticação usa localStorage e não está disponível durante o SSR.
    if (isPlatformBrowser(this.plataformaId)) {
      this.carregarRiscos();
    }
  }

  carregarRiscos(): void {
    if (!isPlatformBrowser(this.plataformaId)) return;

    this.riscosCarregando = true;
    this.erroAoCarregar = false;
    this.mensagemErro = null;
    this.riscosApi
      .listarMinhasAssociacoes()
      .pipe(
        // A API hospedada pode levar alguns segundos para iniciar após um período sem uso.
        timeout({ first: 120_000 }),
        finalize(() => {
          this.riscosCarregando = false;
        }),
      )
      .subscribe({
        next: (riscos) => {
          this.riscosAssociados = riscos;
        },
        error: (erro: HttpErrorResponse | TimeoutError) => {
          this.erroAoCarregar = true;
          this.mensagemErro = this.descreverErro(erro);
        },
      });
  }

  private descreverErro(erro: HttpErrorResponse | TimeoutError): string {
    if (erro instanceof TimeoutError) {
      return 'A API não respondeu em 2 minutos. Verifique sua conexão e tente novamente.';
    }
    if (erro.status === 0) {
      return 'Não foi possível conectar à API de riscos. Verifique sua conexão e tente novamente.';
    }
    if (erro.status === 401) {
      return 'Sua sessão expirou. Entre novamente para consultar os riscos associados.';
    }
    if (erro.status === 403) {
      return 'Sua conta não tem permissão para consultar os riscos associados.';
    }
    return `Não foi possível carregar os riscos associados (HTTP ${erro.status}). Tente novamente.`;
  }
}
