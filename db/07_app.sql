DO $$
BEGIN 
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'app_reservas') THEN
    CREATE ROLE app_reservas LOGIN PASSWORD 'supersenha';
    END IF;
END $$;

REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;

GRANT CONNECT ON DATABASE reservas TO app_reservas;
GRANT USAGE   ON SCHEMA   public   TO app_reservas;

GRANT EXECUTE ON FUNCTION criar_reserva(VARCHAR, VARCHAR, TSTZRANGE, INT, VARCHAR) TO app_reservas;
GRANT EXECUTE ON FUNCTION cancelar_reserva(INT, VARCHAR)                       TO app_reservas;
GRANT EXECUTE ON FUNCTION taxa_ocupacao(INT, DATE)                         TO app_reservas;
GRANT SELECT ON v_agenda_dia, v_reservas_usuario, mv_ocupacao_mensal       TO app_reservas;

ALTER FUNCTION criar_reserva(VARCHAR, VARCHAR, TSTZRANGE, INT, VARCHAR) SECURITY DEFINER SET search_path = public, pg_temp;
ALTER FUNCTION cancelar_reserva(INT, VARCHAR)                       SECURITY DEFINER SET search_path = public, pg_temp;
ALTER FUNCTION taxa_ocupacao(INT, DATE)                         SECURITY DEFINER SET search_path = public, pg_temp;