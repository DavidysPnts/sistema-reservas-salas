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

CREATE TRIGGER trg_auditar_reserva
AFTER INSERT OR UPDATE OR DELETE ON reserva
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_reserva();