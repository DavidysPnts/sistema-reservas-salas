-- Índice 1: Composto em (id_usuario, status)
-- Justificativa: Acelera a busca pelo histórico de reservas de um usuário
-- específico filtrando por status (ex.: v_reservas_usuario e Consulta 3).
CREATE INDEX IF NOT EXISTS idx_reserva_usuario_status
    ON reserva (id_usuario, status);

-- Índice 2: Funcional/composto em (LOWER(horario), status)
-- Justificativa: Acelera consultas por janela temporal de início da reserva
-- (ex.: relatórios mensais, agregações por período e Consulta 4).
CREATE INDEX IF NOT EXISTS idx_reserva_inicio_status
    ON reserva (LOWER(horario), status);

-- Atualiza as estatísticas do otimizador de consultas do PostgreSQL
ANALYZE reserva;