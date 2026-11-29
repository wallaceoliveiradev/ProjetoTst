package br.com.projetotst_api.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;

public record UsuarioRequest(
        @NotBlank String nome,
        @NotBlank @Email @Pattern(regexp = "^[^\\s@]+@[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)*\\.com$") String email,
        @NotBlank @Size(min = 6) String senha,
        String perfil,
        String cargo,
        String status,
        LocalDate dataAdmissao
) {
}
