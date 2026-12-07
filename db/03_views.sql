CREATE VIEW v_agenda_dia AS 
SELECT
    r.id_reserva,
    r.id_sala,
    s.codigo AS codigo_sala,
    s.nome   AS nome_sala,
    ((LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE) AS data,
    ((LOWER(r.horario) AT TIME ZONE 'America/Recife')::time) AS hora_inicio,
    ((UPPER(r.horario) AT TIME ZONE 'America/Recife')::time) AS hora_fim,
    u.nome AS responsavel,
    r.finalidade,
    r.status
FROM reserva r
JOIN sala s    ON s.id_sala    = r.id_sala
JOIN usuario u ON u.id_usuario = r.id_usuario; 

CREATE VIEW v_reservas_usuario AS
SELECT
    r.id_usuario,
    u.nome AS nome_usuario,
    u.matricula,
    r.id_reserva,
    s.codigo AS codigo_sala,
    s.nome AS nome_sala,
    ((LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE) AS data,
    ((LOWER(r.horario) AT TIME ZONE 'America/Recife')::time) AS hora_inicio,
    ((UPPER(r.horario) AT TIME ZONE 'America/Recife')::time) AS hora_fim,
    r.finalidade,
    r.status
FROM reserva r
JOIN sala s    ON s.id_sala    = r.id_sala
JOIN usuario u ON u.id_usuario = r.id_usuario;

CREATE MATERIALIZED VIEW mv_ocupacao_mensal AS
SELECT 
    s.id_sala,
    s.codigo AS codigo_sala,
    s.nome AS nome_sala,
    DATE_TRUNC('month', LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE AS mes,
    COUNT(DISTINCT (LOWER(r.horario) AT TIME ZONE 'America/Recife')::DATE) AS dias_usados
FROM reserva r
JOIN sala s ON s.id_sala  = r.id_sala 
WHERE r.status IN ('ATIVA', 'CONCLUIDA')
GROUP BY s.id_sala , s.codigo, s.nome, mes;