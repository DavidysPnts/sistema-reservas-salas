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