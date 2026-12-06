-- 1. Remove temporariamente os índices para medir o cenário SEM otimização
DROP INDEX IF EXISTS idx_reserva_usuario_status;
DROP INDEX IF EXISTS idx_reserva_inicio_status;
ANALYZE reserva;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id_reserva, id_sala, horario, qtd_pessoas, finalidade
FROM reserva
WHERE id_usuario = 5
  AND status = 'CONCLUIDA'
ORDER BY LOWER(horario) DESC;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id_sala, COUNT(*) AS total, SUM(qtd_pessoas) AS publico_total
FROM reserva
WHERE LOWER(horario) >= TIMESTAMPTZ '2026-06-01 00:00:00-03'
  AND LOWER(horario) <  TIMESTAMPTZ '2026-07-01 00:00:00-03'
  AND status IN ('ATIVA', 'CONCLUIDA')
GROUP BY id_sala;

-- 2. Recria os 2 índices e atualiza as estatísticas do otimizador
CREATE INDEX idx_reserva_usuario_status ON reserva (id_usuario, status);
CREATE INDEX idx_reserva_inicio_status  ON reserva (LOWER(horario), status);
ANALYZE reserva;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id_reserva, id_sala, horario, qtd_pessoas, finalidade
FROM reserva
WHERE id_usuario = 5
  AND status = 'CONCLUIDA'
ORDER BY LOWER(horario) DESC;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id_sala, COUNT(*) AS total, SUM(qtd_pessoas) AS publico_total
FROM reserva
WHERE LOWER(horario) >= TIMESTAMPTZ '2026-06-01 00:00:00-03'
  AND LOWER(horario) <  TIMESTAMPTZ '2026-07-01 00:00:00-03'
  AND status IN ('ATIVA', 'CONCLUIDA')
GROUP BY id_sala;