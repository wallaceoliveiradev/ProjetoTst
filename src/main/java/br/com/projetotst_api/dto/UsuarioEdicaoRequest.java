package br.com.projetotst_api.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record UsuarioEdicaoRequest(
        @NotBlank String nome,
        @NotBlank @Email String email,
        String perfil,
        String cargo,
        String status
) {
}
