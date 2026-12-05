-- 1. TRIGGER DE AUDITORIA (log_reserva)

CREATE OR REPLACE FUNCTION fn_auditar_reserva()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_reserva (
            id_reserva, operacao, status_anterior, status_novo, observacao
        ) VALUES (
            NEW.id_reserva,
            'INSERT',
            NULL,
            NEW.status,
            'Reserva criada'
        );
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO log_reserva (
            id_reserva, operacao, status_anterior, status_novo, observacao
        ) VALUES (
            NEW.id_reserva,
            'UPDATE',
            OLD.status,
            NEW.status,
            CASE
                WHEN OLD.status = 'ATIVA' AND NEW.status = 'CANCELADA' THEN 'Reserva cancelada'
                WHEN OLD.status = 'ATIVA' AND NEW.status = 'CONCLUIDA' THEN 'Reserva concluida'
                WHEN OLD.status = NEW.status THEN 'Dados da reserva alterados'
                ELSE 'Status alterado: ' || OLD.status || ' -> ' || NEW.status
            END
        );
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO log_reserva (
            id_reserva, operacao, status_anterior, status_novo, observacao
        ) VALUES (
            OLD.id_reserva,
            'DELETE',
            OLD.status,
            NULL,
            'Reserva excluida'
        );
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_auditar_reserva ON reserva;
CREATE TRIGGER trg_auditar_reserva
AFTER INSERT OR UPDATE OR DELETE ON reserva
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_reserva();

-- 2. TRIGGER DE REGRAS DE NEGÓCIO (reserva)

CREATE OR REPLACE FUNCTION fn_validar_reserva()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_usuario_ativo     BOOLEAN;
    v_usuario_ocupacao  VARCHAR(20);
    v_sala_ativa        BOOLEAN;
    v_sala_capacidade   INT;
    v_reservas_ativas   INT;
    v_limite_reservas   INT;
    v_limite_duracao    INTERVAL;
BEGIN
    -- 1. Impede alterar status de reserva ja encerrada (CANCELADA ou CONCLUIDA)
    IF TG_OP = 'UPDATE' AND OLD.status IN ('CANCELADA', 'CONCLUIDA') AND NEW.status <> OLD.status THEN
        RAISE EXCEPTION 'Nao e permitido alterar o status de uma reserva ja %.', OLD.status;
    END IF;

    -- Se nao for uma reserva ATIVA (ex: esta sendo cancelada ou concluida agora), encerra validacao
    IF NEW.status <> 'ATIVA' THEN
        RETURN NEW;
    END IF;

    -- 2. Valida existencia e situacao do usuario
    SELECT ativo, ocupacao
      INTO v_usuario_ativo, v_usuario_ocupacao
      FROM usuario
     WHERE id_usuario = NEW.id_usuario;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Usuario (ID %) nao encontrado.', NEW.id_usuario;
    END IF;

    IF NOT v_usuario_ativo THEN
        RAISE EXCEPTION 'Usuario inativo nao pode realizar ou alterar reservas.';
    END IF;

    -- 3. Valida existencia, situacao e capacidade da sala
    SELECT ativa, capacidade
      INTO v_sala_ativa, v_sala_capacidade
      FROM sala
     WHERE id_sala = NEW.id_sala;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sala (ID %) nao encontrada.', NEW.id_sala;
    END IF;

    IF NOT v_sala_ativa THEN
        RAISE EXCEPTION 'A sala selecionada esta inativa/interditada no momento.';
    END IF;

    IF NEW.qtd_pessoas > v_sala_capacidade THEN
        RAISE EXCEPTION 'Quantidade de pessoas (%) excede a capacidade maxima da sala (%).',
            NEW.qtd_pessoas, v_sala_capacidade;
    END IF;

    -- 4. Impede agendamento no passado ao criar nova reserva
    IF TG_OP = 'INSERT' AND LOWER(NEW.horario) < CURRENT_TIMESTAMP THEN
        RAISE EXCEPTION 'Nao e permitido agendar reservas com horario inicial no passado.';
    END IF;

    -- 5. Define limites por perfil de ocupacao (ALUNO vs PROFESSOR)
    IF v_usuario_ocupacao = 'ALUNO' THEN
        v_limite_reservas := 2;
        v_limite_duracao  := INTERVAL '2 hours';
    ELSE
        v_limite_reservas := 3;
        v_limite_duracao  := INTERVAL '4 hours';
    END IF;

    -- 6. Valida duracao maxima por ocupacao
    IF (UPPER(NEW.horario) - LOWER(NEW.horario)) > v_limite_duracao THEN
        RAISE EXCEPTION 'Duracao maxima excedida para % (limite permitido: %).',
            v_usuario_ocupacao, v_limite_duracao;
    END IF;

    -- 7. Valida limite de reservas ATIVAS futuras simultaneas
    SELECT COUNT(*)
      INTO v_reservas_ativas
      FROM reserva
     WHERE id_usuario = NEW.id_usuario
       AND status = 'ATIVA'
       AND UPPER(horario) > CURRENT_TIMESTAMP
       AND (TG_OP = 'INSERT' OR id_reserva <> NEW.id_reserva);

    IF v_reservas_ativas >= v_limite_reservas THEN
        RAISE EXCEPTION 'Limite de % reservas ativas simultaneas atingido para %.',
            v_limite_reservas, v_usuario_ocupacao;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_reserva ON reserva;
CREATE TRIGGER trg_validar_reserva
BEFORE INSERT OR UPDATE ON reserva
FOR EACH ROW
EXECUTE FUNCTION fn_validar_reserva();