import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export type TipoSuporte = 'RISCOS' | 'EPIS' | 'TREINAMENTOS' | 'CERTIFICADOS';

export interface MensagemSuporte {
  id: number;
  usuarioId: number;
  nomeUsuario: string;
  emailUsuario: string;
  tipo: TipoSuporte;
  mensagem: string;
  criadaEm: string;
  visualizada: boolean;
}

@Injectable({ providedIn: 'root' })
export class SuporteApiService {
  private readonly http = inject(HttpClient);
  private readonly url = 'https://crisantemos.onrender.com/api/suporte';

  enviar(tipo: TipoSuporte, mensagem: string): Observable<MensagemSuporte> {
    return this.http.post<MensagemSuporte>(this.url, { tipo, mensagem });
  }

  listarParaAdmin(): Observable<MensagemSuporte[]> {
    return this.http.get<MensagemSuporte[]>(`${this.url}/admin`);
  }

  marcarComoVisualizada(id: number): Observable<MensagemSuporte> {
    return this.http.patch<MensagemSuporte>(`${this.url}/admin/${id}/visualizada`, {});
  }

  excluir(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/admin/${id}`);
  }
}
