INSERT INTO reserva (id_usuario, id_sala, horario, status, qtd_pessoas, finalidade)
SELECT 
	1 + floor(random() * 21)::int AS id_usuario,
	s.id_sala,
	tstzrange(
		(DATE '2026-01-05' + d.n + h.hora * INTERVAL '1 hour')       AT TIME ZONE 'America/Recife',
		(DATE '2026-01-05' + d.n + (h.hora + 2) * INTERVAL '1 hour') AT TIME ZONE 'America/Recife',
		'[)'
	),
	CASE 
		WHEN s.bloco = 'A' AND random() < 0.05 THEN 'CANCELADA'::status_reserva
		ELSE 'CONCLUIDA'::status_reserva
	END,
	1 + floor(random() * s.capacidade)::int,
	'Aulas'
FROM sala s 
CROSS JOIN GENERATE_SERIES(40, 340) AS d(n) 
CROSS JOIN generate_series(6, 18, 2) AS h(hora) 
WHERE s.ativa
AND random() < 0.5;

INSERT INTO reserva (id_usuario, id_sala, horario, qtd_pessoas, finalidade)
SELECT
    u.id_usuario,
    1 + (u.id_usuario % 12),
    tstzrange(
        (DATE '2026-12-14' + u.id_usuario + 8 * INTERVAL '1 hour')  AT TIME ZONE 'America/Recife',
        (DATE '2026-12-14' + u.id_usuario + 10 * INTERVAL '1 hour') AT TIME ZONE 'America/Recife',
        '[)'
    ),
    10,
    'Reserva futura de exemplo'
FROM usuario u
WHERE u.ativo;

REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;
ANALYZE;