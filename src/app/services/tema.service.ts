import { DOCUMENT, isPlatformBrowser } from '@angular/common';
import { Injectable, PLATFORM_ID, inject, signal } from '@angular/core';

export type ModoTema = 'claro' | 'escuro' | 'sistema';

@Injectable({ providedIn: 'root' })
export class TemaService {
  private readonly documento = inject(DOCUMENT);
  private readonly navegador = isPlatformBrowser(inject(PLATFORM_ID));
  private readonly preferenciaSistema =
    this.navegador && typeof window.matchMedia === 'function'
      ? window.matchMedia('(prefers-color-scheme: dark)')
      : null;

  readonly modo = signal<ModoTema>('sistema');
  readonly escuro = signal(false);

  constructor() {
    if (!this.navegador) return;

    try {
      const salvo = localStorage.getItem('sst-tema');
      if (salvo === 'claro' || salvo === 'escuro') this.modo.set(salvo);
    } catch {
      // A escolha continua funcionando nesta sessão se o armazenamento estiver indisponível.
    }

    this.preferenciaSistema?.addEventListener('change', () => this.aplicar());
    this.aplicar();
  }

  alternar(): void {
    this.definir(this.escuro() ? 'claro' : 'escuro');
  }

  definir(modo: ModoTema): void {
    this.modo.set(modo);
    if (!this.navegador) return;

    try {
      if (modo === 'sistema') localStorage.removeItem('sst-tema');
      else localStorage.setItem('sst-tema', modo);
    } catch {
      // A escolha continua funcionando nesta sessão se o armazenamento estiver indisponível.
    }

    this.aplicar();
  }

  private aplicar(): void {
    const ativo =
      this.modo() === 'escuro' ||
      (this.modo() === 'sistema' && !!this.preferenciaSistema?.matches);

    this.escuro.set(ativo);
    if (this.navegador) this.documento.documentElement.dataset['tema'] = ativo ? 'escuro' : 'claro';
  }
}
