import { Component, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthService } from '../../services/auth.service';
import { Dialog } from '../../shared/dialog/dialog';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [FormsModule, Dialog],
  templateUrl: './login.html',
  styleUrl: './login.scss',
})
export class Login implements OnInit {
  usuario = '';
  senha = '';
  autenticando = false;
  erroLogin = '';

  // Controle da mensagem flutuante
  mensagemFlutuante = '';
  mostrarMensagem = false;

  constructor(
    private authService: AuthService,
    private router: Router,
    private route: ActivatedRoute,
  ) {}

  ngOnInit(): void {
    if (this.route.snapshot.queryParamMap.get('sessao') === 'expirada') {
      this.erroLogin = 'Sua sessão expirou. Entre novamente para carregar os dados do sistema.';
    }
  }

  fazerLogin(): void {
    if (this.autenticando) {
      return;
    }

    this.erroLogin = '';
    this.autenticando = true;
    this.authService.loginApi(this.usuario.trim(), this.senha).subscribe({
      next: () => {
        this.autenticando = false;
        this.router.navigate(['/sistema']);
      },
      error: (erro: HttpErrorResponse) => {
        this.autenticando = false;
        if (erro.status === 423) {
          this.erroLogin = 'Conta Inativa ,por bloqueio';
        } else if (erro.status === 403) {
          this.erroLogin = 'Conta Inativa';
        } else if (erro.status === 401 || erro.status === 400) {
          this.erroLogin = 'loguin ou senha errados , Tente novamente ';
        } else {
          const mensagem = this.obterMensagemErro(erro);
          this.mostrarMensagemFlutuante(mensagem.titulo, mensagem.texto);
        }
      },
    });
  }

  private obterMensagemErro(erro: HttpErrorResponse): { titulo: string; texto: string } {
    if (erro.status === 0) {
      return {
        titulo: 'API indisponível',
        texto:
          'Não foi possível conectar a https://crisantemos.onrender.com Confirme que o backend está iniciado e que a origem do frontend está liberada no CORS.',
      };
    }

    if (erro.status === 400) {
      return {
        titulo: 'Dados inválidos',
        texto:
          'O backend exige um e-mail válido e uma senha preenchida. Confira os dados e tente novamente.',
      };
    }

    if (erro.status === 401) {
      return {
        titulo: 'Credenciais recusadas',
        texto:
          'O backend não autenticou essa conta. Confirme se o e-mail e a senha pertencem ao mesmo banco usado pela API e se o usuário está ATIVO.',
      };
    }

    return {
      titulo: 'Erro no login',
      texto: `O backend respondeu com HTTP ${erro.status}. Confira os logs da API para identificar a causa.`,
    };
  }

  abrirRecuperacao(): void {
    this.mostrarMensagemFlutuante(
      'Recuperação de senha',
      'Solicite a redefinição da senha ao administrador do sistema.',
    );
  }

  mostrarMensagemFlutuante(titulo: string, mensagem: string): void {
    this.mensagemFlutuante = `${titulo}|${mensagem}`;

    this.mostrarMensagem = true;
  }

  fecharMensagem(): void {
    this.mostrarMensagem = false;
    this.mensagemFlutuante = '';
  }

  getTituloMensagem(): string {
    return this.mensagemFlutuante.split('|')[0] || '';
  }

  getTextoMensagem(): string {
    return this.mensagemFlutuante.split('|')[1] || '';
  }
}
