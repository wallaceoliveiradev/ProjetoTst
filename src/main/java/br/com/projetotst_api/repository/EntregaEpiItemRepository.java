package br.com.projetotst_api.repository;

import br.com.projetotst_api.entity.EntregaEpiItem;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface EntregaEpiItemRepository extends JpaRepository<EntregaEpiItem, Long> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select item from EntregaEpiItem item where item.id = :id")
    Optional<EntregaEpiItem> findByIdForUpdate(@Param("id") Long id);
}
