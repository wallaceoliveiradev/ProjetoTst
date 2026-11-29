import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface EpisApiItem {
  id: number;
  nome: string;
  categoria: string;
  dataEntrada: string;
  quantidade: number;
  validade: string;
  ca: string;
}

export interface EntregaEpiApi {
  id: number;
  funcionarioId: number;
  funcionario: string;
  dataEntrega: string;
  observacoes: string | null;
  epi: string;
  quantidade: number;
  dataValidade: string;
  ca: string;
  remessas: Array<{
    itemId?: number;
    remessaId: number;
    nome?: string;
    quantidade: number;
    quantidadeDevolvida?: number;
    dataValidade: string;
    ca?: string;
  }>;
  itens: Array<{ nome: string; quantidade: number }>;
}

export interface EpiCatalogoApi {
  nome: string;
  categoria: string;
  ca: string;
}

export interface EntregaEpiRequestApi {
  funcionarioId: number;
  dataEntrega: string;
  observacoes: string;
  itens: Array<{ nome: string; quantidade: number }>;
}

export interface SolicitacaoEpiApi {
  id: number;
  usuarioId: number;
  nomeUsuario: string;
  emailUsuario: string;
  tipo: 'SOLICITACAO' | 'DEVOLUCAO';
  epi: string;
  quantidade: number;
  motivo: string;
  criadaEm: string;
  visualizada: boolean;
}

@Injectable({ providedIn: 'root' })
export class EpisApiService {
  private readonly http = inject(HttpClient);
  private readonly url = 'https://crisantemos.onrender.com/api/epis';

  listar(): Observable<EpisApiItem[]> {
    return this.http.get<EpisApiItem[]>(this.url);
  }

  listarCatalogoColaborador(): Observable<EpiCatalogoApi[]> {
    return this.http.get<EpiCatalogoApi[]>(`${this.url}/catalogo`);
  }

  criar(epi: Omit<EpisApiItem, 'id'>): Observable<EpisApiItem> {
    return this.http.post<EpisApiItem>(this.url, epi);
  }

  atualizar(id: number, epi: Omit<EpisApiItem, 'id'>): Observable<EpisApiItem> {
    return this.http.put<EpisApiItem>(`${this.url}/${id}`, epi);
  }

  excluir(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }

  listarEntregas(): Observable<EntregaEpiApi[]> {
    return this.http.get<EntregaEpiApi[]>(`${this.url}/entregas`);
  }

  listarMinhasEntregas(): Observable<EntregaEpiApi[]> {
    return this.http.get<EntregaEpiApi[]>(`${this.url}/entregas/minhas`);
  }

  devolverMinhasUnidades(itens: Array<{ itemId: number; quantidade: number }>): Observable<void> {
    return this.http.post<void>(`${this.url}/entregas/minhas/devolver`, { itens });
  }

  salvarEntrega(request: EntregaEpiRequestApi, id?: number): Observable<EntregaEpiApi> {
    return id === undefined
      ? this.http.post<EntregaEpiApi>(`${this.url}/entregas`, request)
      : this.http.put<EntregaEpiApi>(`${this.url}/entregas/${id}`, request);
  }

  excluirEntrega(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/entregas/${id}`);
  }

  enviarSolicitacaoEpi(request: {
    tipo: 'SOLICITACAO' | 'DEVOLUCAO';
    epi: string;
    quantidade: number;
    motivo: string;
  }): Observable<SolicitacaoEpiApi> {
    return this.http.post<SolicitacaoEpiApi>('https://crisantemos.onrender.com/api/solicitacoes-epis', request);
  }

  listarSolicitacoesEpiAdmin(): Observable<SolicitacaoEpiApi[]> {
    return this.http.get<SolicitacaoEpiApi[]>('https://crisantemos.onrender.com/api/solicitacoes-epis/admin');
  }

  marcarSolicitacaoEpiVisualizada(id: number): Observable<SolicitacaoEpiApi> {
    return this.http.patch<SolicitacaoEpiApi>(
      `https://crisantemos.onrender.com/api/solicitacoes-epis/admin/${id}/visualizada`,
      {},
    );
  }
}
