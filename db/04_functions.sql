DROP FUNCTION IF EXISTS criar_reserva(INT, INT, TSTZRANGE, INT, VARCHAR);

CREATE OR REPLACE FUNCTION criar_reserva(
    p_matricula   VARCHAR,
    p_codigo_sala VARCHAR,
    p_horario     TSTZRANGE,
    p_num_pessoas INT,
    p_finalidade  VARCHAR(150)
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_usuario INT;
    v_id_sala    INT;
    v_id_reserva INT;
BEGIN
    SELECT id_usuario INTO v_id_usuario
    FROM usuario WHERE matricula = p_matricula;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrícula % não encontrada', p_matricula;
    END IF;

    SELECT id_sala INTO v_id_sala
    FROM sala WHERE codigo = p_codigo_sala;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sala % não encontrada', p_codigo_sala;
    END IF;

    INSERT INTO reserva(id_usuario, id_sala, horario, qtd_pessoas, finalidade)
    VALUES (v_id_usuario, v_id_sala, p_horario, p_num_pessoas, p_finalidade)
    RETURNING id_reserva INTO v_id_reserva;

    RETURN v_id_reserva;

EXCEPTION
    WHEN exclusion_violation THEN
        RAISE EXCEPTION 'A sala já está reservada nesse horário.';
END;
$$;

DROP FUNCTION IF EXISTS cancelar_reserva(INT, INT);

CREATE OR REPLACE FUNCTION cancelar_reserva(
	p_reserva   INT,
	p_matricula VARCHAR
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE 
	v_id_usuario INT;
	v_dono       INT;
	v_status     STATUS_RESERVA;
	v_horario    TSTZRANGE;
BEGIN 
	SELECT id_usuario INTO v_id_usuario
	FROM usuario WHERE matricula = p_matricula;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Matrícula % não encontrada', p_matricula;
	END IF;

	SELECT id_usuario, status, horario
	INTO v_dono, v_status, v_horario
	FROM reserva
	WHERE id_reserva = p_reserva
	FOR UPDATE;

	IF NOT FOUND THEN
	RAISE EXCEPTION 'Reserva % não encontrada', p_reserva;
	END IF;
	
	IF v_dono IS DISTINCT FROM v_id_usuario THEN
	RAISE EXCEPTION 'A reserva só pode ser cancelada pelo usuário que reservou';
	END IF;
	
	IF v_status NOT IN ('ATIVA') THEN
	RAISE EXCEPTION 'A reserva % não está ativa', p_reserva;
	END IF;
	
	IF LOWER(v_horario) <= CURRENT_TIMESTAMP THEN
	RAISE EXCEPTION 'Não é possível cancelar uma reserva depois do horário de inicio';
	END IF;
	
	UPDATE reserva r
	SET status = 'CANCELADA'
	WHERE id_reserva = p_reserva;
END;
$$;

CREATE OR REPLACE FUNCTION taxa_ocupacao(
	p_sala INT,
	p_mes DATE
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
	v_inicio            TIMESTAMP;
	v_fim               TIMESTAMP;
	v_horas_reservadas  NUMERIC;
	v_horas_disponiveis NUMERIC;
BEGIN 
	IF NOT EXISTS (SELECT 1 FROM sala WHERE id_sala = p_sala) THEN
	RAISE EXCEPTION 'Sala % não encontrada', p_sala;
	END IF;

	v_inicio := DATE_TRUNC('month', p_mes::timestamp);
	v_fim    := v_inicio + INTERVAL '1 month';
	
	SELECT COALESCE(SUM(EXTRACT(EPOCH FROM (UPPER(horario) - LOWER(horario)))), 0) / 3600  
	INTO v_horas_reservadas
	FROM reserva
	WHERE id_sala = p_sala
	AND status IN ('ATIVA', 'CONCLUIDA')
	AND LOWER(horario) >= v_inicio AT TIME ZONE 'America/Recife'
	AND LOWER(horario) < v_fim     AT TIME ZONE 'America/Recife';
	
	v_horas_disponiveis := (v_fim::date - v_inicio::date) * 14;
	
	RETURN ROUND(v_horas_reservadas / v_horas_disponiveis * 100, 2);
END;
$$;














