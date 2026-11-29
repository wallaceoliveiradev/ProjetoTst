import { HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { HttpInterceptorFn } from '@angular/common/http';
import { Router } from '@angular/router';
import { catchError, throwError } from 'rxjs';
import { AuthService } from './auth.service';

export const authInterceptor: HttpInterceptorFn = (request, next) => {
  if (typeof window === 'undefined') {
    return next(request);
  }

  if (request.url.includes('/api/auth/login')) {
    return next(request);
  }

  const token = localStorage.getItem('accessToken');
  if (!token) {
    return next(request);
  }

  const authService = inject(AuthService);
  const router = inject(Router);
  // Do not send a token the client already knows has expired. The API will
  // otherwise reject every protected request with 401 until the user logs in.
  const expiresAt = Number(localStorage.getItem('tokenExpiresAt'));
  if (!Number.isFinite(expiresAt) || expiresAt <= Date.now()) {
    encerrarSessao(authService, router);
    return throwError(
      () => new HttpErrorResponse({ status: 401, statusText: 'Unauthorized', url: request.url }),
    );
  }

  return next(
    request.clone({
      setHeaders: { Authorization: `Bearer ${token}` },
    }),
  ).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 401) {
        encerrarSessao(authService, router);
      }
      return throwError(() => error);
    }),
  );
};

function encerrarSessao(authService: AuthService, router: Router): void {
  authService.logout();
  if (!router.url.startsWith('/login')) {
    void router.navigate(['/login'], { queryParams: { sessao: 'expirada' } });
  }
}
