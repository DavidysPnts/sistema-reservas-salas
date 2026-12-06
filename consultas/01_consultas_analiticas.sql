-- CONSULTA 1: Ranking de utilização das salas por bloco
SELECT
    s.bloco,
    s.codigo AS codigo_sala,
    s.nome AS nome_sala,
    s.tipo,
    COUNT(r.id_reserva) AS total_reservas,
    ROUND(
        COALESCE(SUM(EXTRACT(EPOCH FROM (UPPER(r.horario) - LOWER(r.horario))) / 3600), 0)::NUMERIC,
        2
    ) AS total_horas_reservadas,
    RANK() OVER (
        PARTITION BY s.bloco
        ORDER BY COUNT(r.id_reserva) DESC,
                 COALESCE(SUM(EXTRACT(EPOCH FROM (UPPER(r.horario) - LOWER(r.horario)))), 0) DESC
    ) AS ranking_no_bloco
FROM sala s
LEFT JOIN reserva r
       ON r.id_sala = s.id_sala
      AND r.status IN ('ATIVA', 'CONCLUIDA')
GROUP BY s.id_sala, s.bloco, s.codigo, s.nome, s.tipo
ORDER BY s.bloco, ranking_no_bloco;