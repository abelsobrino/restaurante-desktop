package pe.edu.utp.restaurante.service;

import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

@Service
public class StockService {
    private final JdbcTemplate jdbc;

    public StockService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public Integer stockDisponible(Long platoId) {
        if (platoId == null) return 0;
        Integer valor = jdbc.query(
                "select stock_disponible from lf_equiv_disponibilidad where plato_id = ?",
                rs -> rs.next() ? rs.getInt(1) : 0,
                platoId
        );
        return valor == null ? 0 : valor;
    }

    public Map<Long, Integer> stockDisponible(Collection<Long> platoIds) {
        if (platoIds == null || platoIds.isEmpty()) return Collections.emptyMap();
        Map<Long, Integer> resultado = new HashMap<>();
        for (Long id : platoIds) resultado.put(id, 0);
        jdbc.query("select plato_id, stock_disponible from lf_equiv_disponibilidad", rs -> {
            long id = rs.getLong("plato_id");
            if (resultado.containsKey(id)) resultado.put(id, rs.getInt("stock_disponible"));
        });
        return resultado;
    }

    public void validarCarrito(Map<Long, Integer> cantidades) {
        Map<Long,Long> requeridos = new HashMap<>();
        Map<Long,Long> saldos = new HashMap<>();
        for (var item : cantidades.entrySet()) {
            validarStock(item.getKey(), item.getValue(), "plato " + item.getKey());
            jdbc.query("select grupo_stock, unidades_por_presentacion, unidades_stock from lf_equiv_disponibilidad where plato_id=?", rs -> {
                Long grupo = (Long) rs.getObject("grupo_stock");
                if (grupo != null) {
                    requeridos.merge(grupo, (long) item.getValue() * rs.getInt("unidades_por_presentacion"), Long::sum);
                    saldos.merge(grupo, rs.getLong("unidades_stock"), Math::min);
                }
            }, item.getKey());
        }
        for (var r : requeridos.entrySet()) if (r.getValue() > saldos.get(r.getKey()))
            throw new IllegalStateException("Stock compartido insuficiente: se requieren " + r.getValue() + " unidades base y quedan " + saldos.get(r.getKey()) + ".");
    }

    public void validarStock(Long platoId, int cantidad, String nombrePlato) {
        if (cantidad <= 0) throw new IllegalArgumentException("La cantidad debe ser mayor que cero.");
        int disponible = stockDisponible(platoId);
        if (disponible < cantidad) {
            String nombre = nombrePlato == null || nombrePlato.isBlank() ? "el plato" : nombrePlato;
            throw new IllegalStateException("No hay stock suficiente de " + nombre + ". Disponible: " + disponible + ".");
        }
    }
}
