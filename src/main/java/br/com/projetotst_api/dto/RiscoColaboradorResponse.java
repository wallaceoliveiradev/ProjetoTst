package br.com.projetotst_api.dto;

import br.com.projetotst_api.entity.Usuario;

public record RiscoColaboradorResponse(Long id, String nome, String email, String cargo) {
    public static RiscoColaboradorResponse from(Usuario usuario) {
        return new RiscoColaboradorResponse(
                usuario.getId(),
                usuario.getNome(),
                usuario.getEmail(),
                usuario.getCargo());
    }
}
