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

-- CONSULTA 2: Salas com alta demanda e taxa média de lotação >= 50%
SELECT
    s.codigo AS codigo_sala,
    s.nome AS nome_sala,
    s.capacidade,
    COUNT(r.id_reserva) AS qtd_reservas,
    ROUND(AVG(r.qtd_pessoas), 1) AS media_pessoas,
    ROUND((AVG(r.qtd_pessoas) / s.capacidade) * 100, 2) AS percentual_lotacao_media
FROM sala s
JOIN reserva r ON r.id_sala = s.id_sala
WHERE r.status IN ('ATIVA', 'CONCLUIDA')
GROUP BY s.id_sala, s.codigo, s.nome, s.capacidade
HAVING COUNT(r.id_reserva) >= 500
   AND (AVG(r.qtd_pessoas) / s.capacidade) >= 0.50
ORDER BY percentual_lotacao_media DESC;

-- CONSULTA 3: Usuários com consumo de horas acima da média institucional
SELECT
    u.matricula,
    u.nome,
    u.ocupacao,
    COUNT(r.id_reserva) AS total_reservas,
    ROUND(
        SUM(EXTRACT(EPOCH FROM (UPPER(r.horario) - LOWER(r.horario))) / 3600)::NUMERIC,
        2
    ) AS horas_totais
FROM usuario u
JOIN reserva r ON r.id_usuario = u.id_usuario
WHERE r.status IN ('ATIVA', 'CONCLUIDA')
GROUP BY u.id_usuario, u.matricula, u.nome, u.ocupacao
HAVING SUM(EXTRACT(EPOCH FROM (UPPER(r.horario) - LOWER(r.horario))) / 3600) > (
    SELECT AVG(horas_usuario)
    FROM (
        SELECT SUM(EXTRACT(EPOCH FROM (UPPER(horario) - LOWER(horario))) / 3600) AS horas_usuario
        FROM reserva
        WHERE status IN ('ATIVA', 'CONCLUIDA')
        GROUP BY id_usuario
    ) sub_medias
)
ORDER BY horas_totais DESC;

-- CONSULTA 4: Evolução mensal e variação percentual por tipo de sala
WITH resumo_mensal AS (
    SELECT
        s.tipo AS tipo_sala,
        DATE_TRUNC('month', LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE AS mes,
        COUNT(r.id_reserva) AS total_reservas,
        SUM(r.qtd_pessoas) AS total_participantes
    FROM reserva r
    JOIN sala s ON s.id_sala = r.id_sala
    WHERE r.status IN ('ATIVA', 'CONCLUIDA')
    GROUP BY s.tipo, DATE_TRUNC('month', LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE
)
SELECT
    tipo_sala,
    TO_CHAR(mes, 'YYYY-MM') AS mes_referencia,
    total_reservas,
    total_participantes,
    LAG(total_reservas) OVER (PARTITION BY tipo_sala ORDER BY mes) AS reservas_mes_anterior,
    ROUND(
        ((total_reservas - LAG(total_reservas) OVER (PARTITION BY tipo_sala ORDER BY mes))::NUMERIC
        / NULLIF(LAG(total_reservas) OVER (PARTITION BY tipo_sala ORDER BY mes), 0)) * 100,
        2
    ) AS variacao_percentual
FROM resumo_mensal
ORDER BY tipo_sala, mes;

-- CONSULTA 5: Inventário de recursos em salas sem nenhuma reserva cancelada
SELECT
    s.codigo AS codigo_sala,
    s.nome AS nome_sala,
    s.bloco,
    COALESCE(
        STRING_AGG(rec.nome || ' (' || sr.quantidade || 'x)', ', ' ORDER BY rec.nome),
        'Sem recursos cadastrados'
    ) AS inventario_recursos
FROM sala s
LEFT JOIN sala_recurso sr ON sr.id_sala = s.id_sala
LEFT JOIN recurso rec ON rec.id_recurso = sr.id_recurso
WHERE s.ativa = TRUE
  AND NOT EXISTS (
      SELECT 1
      FROM reserva r
      WHERE r.id_sala = s.id_sala
        AND r.status = 'CANCELADA'
  )
GROUP BY s.id_sala, s.codigo, s.nome, s.bloco
ORDER BY s.bloco, s.codigo;