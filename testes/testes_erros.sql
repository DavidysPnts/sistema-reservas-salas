-- =====================================================================
-- testes/testes_erros.sql
-- Testa as regras de negócio do banco (casos que DEVEM falhar e casos
-- que DEVEM funcionar).
--
-- Como rodar (com o banco já criado e populado):
--     psql -d reservas -f testes/testes_erros.sql
-- Rode com o usuário DONO do banco (o mesmo que criou as tabelas),
-- porque o teste de "cancelar reserva já iniciada" precisa desligar
-- uma trigger por um instante.
--
-- Não suja o banco: tudo roda dentro de uma transação que termina
-- em ROLLBACK, então nada do que for criado aqui fica salvo.
-- (Única exceção: o contador de ids dos usuários avança, o que é normal.)
--
-- Como funciona: cada teste chama uma de 3 funções auxiliares:
--   teste_erro(descricao, comando, trecho_esperado)
--       -> o comando DEVE dar erro e a mensagem DEVE conter o trecho.
--   teste_ok(descricao, comando)
--       -> o comando DEVE funcionar sem erro.
--   teste_verdade(descricao, consulta)
--       -> a consulta DEVE devolver TRUE.
-- Cada resultado (PASSOU/FALHOU) é guardado e mostrado no final.
-- =====================================================================

BEGIN;

-- Esconde a saída dos "SELECT pg_temp.teste_..." (cada um imprimiria uma
-- tabela vazia). Só o resultado final será mostrado, no fim do arquivo.
-- (No Windows, troque /dev/null por NUL.)
\o /dev/null

-- ---------------------------------------------------------------------
-- PREPARAÇÃO: tabela de resultados e funções auxiliares.
-- São TEMPORÁRIAS (somem sozinhas no fim da sessão) e ficam no schema
-- pg_temp, por isso precisam ser chamadas como pg_temp.nome(...).
-- ---------------------------------------------------------------------

CREATE TEMP TABLE resultado_teste (
    id        INT GENERATED ALWAYS AS IDENTITY,
    descricao TEXT,
    passou    BOOLEAN
);

-- Devolve o id de um usuário a partir da matrícula.
CREATE FUNCTION pg_temp.uid(p_matricula TEXT) RETURNS INT
LANGUAGE sql AS $$
    SELECT id_usuario FROM usuario WHERE matricula = p_matricula;
$$;

-- Devolve o id de uma sala a partir do código (ex.: 'A101').
CREATE FUNCTION pg_temp.sid(p_codigo TEXT) RETURNS INT
LANGUAGE sql AS $$
    SELECT id_sala FROM sala WHERE codigo = p_codigo;
$$;

-- Monta o período de uma reserva: daqui a p_dias dias, das horas
-- p_ini até p_fim (horário de Recife). Ex.: faixa(45, 14, 16) = daqui a
-- 45 dias, das 14h às 16h. Usamos datas relativas a HOJE para o teste
-- não quebrar quando a data de hoje passar.
CREATE FUNCTION pg_temp.faixa(p_dias INT, p_ini INT, p_fim INT) RETURNS TSTZRANGE
LANGUAGE sql AS $$
    SELECT tstzrange(
        (CURRENT_DATE + p_dias + p_ini * INTERVAL '1 hour') AT TIME ZONE 'America/Recife',
        (CURRENT_DATE + p_dias + p_fim * INTERVAL '1 hour') AT TIME ZONE 'America/Recife',
        '[)');
$$;

-- Atalho que só chama a criar_reserva(...) do projeto.
CREATE FUNCTION pg_temp.reservar(p_matricula TEXT, p_codigo_sala TEXT,
                                 p_dias INT, p_ini INT, p_fim INT,
                                 p_pessoas INT DEFAULT 5) RETURNS INT
LANGUAGE sql AS $$
    SELECT criar_reserva(pg_temp.uid(p_matricula), pg_temp.sid(p_codigo_sala),
                         pg_temp.faixa(p_dias, p_ini, p_fim), p_pessoas,
                         'Teste automatizado');
$$;

-- Acha o id da (última) reserva de um usuário numa sala com certo status.
CREATE FUNCTION pg_temp.id_res(p_matricula TEXT, p_codigo_sala TEXT, p_status TEXT) RETURNS INT
LANGUAGE sql AS $$
    SELECT MAX(id_reserva) FROM reserva
     WHERE id_usuario = pg_temp.uid(p_matricula)
       AND id_sala    = pg_temp.sid(p_codigo_sala)
       AND status     = p_status::status_reserva;
$$;

-- O comando DEVE funcionar.
CREATE FUNCTION pg_temp.teste_ok(p_descricao TEXT, p_comando TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_comando;
    INSERT INTO resultado_teste (descricao, passou) VALUES (p_descricao, TRUE);
EXCEPTION WHEN OTHERS THEN
    INSERT INTO resultado_teste (descricao, passou)
    VALUES (p_descricao || '  [erro inesperado: ' || SQLERRM || ']', FALSE);
END;
$$;

-- O comando DEVE dar erro, e a mensagem DEVE conter p_trecho.
CREATE FUNCTION pg_temp.teste_erro(p_descricao TEXT, p_comando TEXT, p_trecho TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_comando;
    INSERT INTO resultado_teste (descricao, passou)
    VALUES (p_descricao || '  [deveria dar erro, mas passou]', FALSE);
EXCEPTION WHEN OTHERS THEN
    IF POSITION(p_trecho IN SQLERRM) > 0 THEN
        INSERT INTO resultado_teste (descricao, passou) VALUES (p_descricao, TRUE);
    ELSE
        INSERT INTO resultado_teste (descricao, passou)
        VALUES (p_descricao || '  [mensagem recebida: ' || SQLERRM || ']', FALSE);
    END IF;
END;
$$;

-- A consulta DEVE devolver TRUE.
CREATE FUNCTION pg_temp.teste_verdade(p_descricao TEXT, p_consulta TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE
    v_resultado BOOLEAN;
BEGIN
    EXECUTE p_consulta INTO v_resultado;
    INSERT INTO resultado_teste (descricao, passou)
    VALUES (p_descricao, COALESCE(v_resultado, FALSE));
EXCEPTION WHEN OTHERS THEN
    INSERT INTO resultado_teste (descricao, passou)
    VALUES (p_descricao || '  [erro inesperado: ' || SQLERRM || ']', FALSE);
END;
$$;

-- Usuários só para os testes (assim os testes não dependem de quantas
-- reservas o seed ou a carga em massa já deram para os usuários reais).
-- Alunos: limite 2 reservas e 2h. Professores: limite 3 reservas e 4h.
INSERT INTO usuario (nome, matricula, email, ocupacao)
SELECT 'Aluno de Teste ' || n, 'T-ALUNO' || n, 't.aluno' || n || '@teste.edu', 'ALUNO'
FROM generate_series(1, 6) AS n;

INSERT INTO usuario (nome, matricula, email, ocupacao)
SELECT 'Professor de Teste ' || n, 'T-PROF' || n, 't.prof' || n || '@teste.edu', 'PROFESSOR'
FROM generate_series(1, 5) AS n;


-- =====================================================================
-- 1. USUÁRIO E SALA (regra: usuário e sala devem existir e estar ativos)
-- =====================================================================

SELECT pg_temp.teste_erro('1.1 Usuário inativo não pode reservar',
    $$SELECT pg_temp.reservar('2026017', 'A101', 45, 14, 16)$$,
    'Usuario inativo');

SELECT pg_temp.teste_erro('1.2 Usuário inexistente',
    $$SELECT criar_reserva(999999, pg_temp.sid('A101'), pg_temp.faixa(45, 14, 16), 5, 'Teste')$$,
    'nao encontrado');

SELECT pg_temp.teste_erro('1.3 Sala inativa (B301 em reforma)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'B301', 45, 14, 16)$$,
    'inativa/interditada');

SELECT pg_temp.teste_erro('1.4 Sala inexistente',
    $$SELECT criar_reserva(pg_temp.uid('T-ALUNO2'), 999999, pg_temp.faixa(45, 14, 16), 5, 'Teste')$$,
    'nao encontrada');


-- =====================================================================
-- 2. CAPACIDADE E DADOS BÁSICOS (LAB05 comporta 18 pessoas)
-- =====================================================================

SELECT pg_temp.teste_erro('2.1 Mais pessoas do que a capacidade da sala (19 > 18)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'LAB05', 45, 14, 16, 19)$$,
    'excede a capacidade');

SELECT pg_temp.teste_ok('2.2 Exatamente a capacidade da sala é aceita (18 = 18)',
    $$SELECT pg_temp.reservar('T-PROF3', 'LAB05', 70, 14, 16, 18)$$);

SELECT pg_temp.teste_erro('2.3 Quantidade de pessoas igual a zero (CHECK)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', 45, 14, 16, 0)$$,
    'ck_reserva_qtd_pessoas');

SELECT pg_temp.teste_erro('2.4 Finalidade curta demais (CHECK)',
    $$SELECT criar_reserva(pg_temp.uid('T-ALUNO2'), pg_temp.sid('A101'), pg_temp.faixa(45, 14, 16), 5, 'ab')$$,
    'ck_reserva_finalidade');


-- =====================================================================
-- 3. HORÁRIO: passado, expediente (06h às 20h, no mesmo dia) e duração
-- NOTA: quando quem barra é um CHECK da tabela (e não a trigger), a
-- mensagem é a técnica do PostgreSQL. Por isso os testes procuram o
-- NOME DA CONSTRAINT na mensagem.
-- =====================================================================

SELECT pg_temp.teste_erro('3.1 Reserva no passado (ontem)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', -1, 14, 16)$$,
    'passado');

-- Um período vazio quebra mais de um CHECK ao mesmo tempo (_valido e
-- _formato). O PostgreSQL avisa do primeiro que encontrar (em ordem
-- alfabética de nome), então procuramos só o começo comum do nome.
SELECT pg_temp.teste_erro('3.2 Horário vazio (início = fim)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', 45, 14, 14)$$,
    'ck_reserva_horario');

SELECT pg_temp.teste_erro('3.3 Começa antes do expediente (05h às 07h)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', 45, 5, 7)$$,
    'ck_reserva_horario_funcion');

SELECT pg_temp.teste_erro('3.4 Termina depois do expediente (19h às 21h)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', 45, 19, 21)$$,
    'ck_reserva_horario_funcion');

SELECT pg_temp.teste_erro('3.5 Atravessa a meia-noite (22h às 02h)',
    $$SELECT pg_temp.reservar('T-PROF2', 'A101', 45, 22, 26)$$,
    'ck_reserva_horario_funcion');

SELECT pg_temp.teste_ok('3.6 Começar exatamente às 06h é aceito',
    $$SELECT pg_temp.reservar('T-ALUNO6', 'B201', 70, 6, 8)$$);

SELECT pg_temp.teste_ok('3.7 Terminar exatamente às 20h é aceito',
    $$SELECT pg_temp.reservar('T-ALUNO6', 'B201', 70, 18, 20)$$);

SELECT pg_temp.teste_erro('3.8 Aluno com 3h de duração (limite do aluno: 2h)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A101', 45, 14, 17)$$,
    'Duracao maxima excedida para ALUNO');

SELECT pg_temp.teste_erro('3.9 Professor com 5h de duração (limite do professor: 4h)',
    $$SELECT pg_temp.reservar('T-PROF2', 'A101', 45, 13, 18)$$,
    'Duracao maxima excedida para PROFESSOR');

SELECT pg_temp.teste_ok('3.10 Professor com exatamente 4h é aceito',
    $$SELECT pg_temp.reservar('T-PROF3', 'A101', 70, 8, 12)$$);


-- =====================================================================
-- 4. CONFLITO DE HORÁRIO (EXCLUDE) E RESERVAS COLADAS
-- Cenário: A102, daqui a 50 dias, T-ALUNO2 reserva das 14h às 16h.
-- =====================================================================

SELECT pg_temp.teste_ok('4.1 Reserva base (A102, 14h-16h)',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'A102', 50, 14, 16)$$);

SELECT pg_temp.teste_erro('4.2 Mesmo horário, mesma sala',
    $$SELECT pg_temp.reservar('T-PROF2', 'A102', 50, 14, 16)$$,
    'reservada nesse horário');

SELECT pg_temp.teste_erro('4.3 Sobreposição parcial (15h-17h)',
    $$SELECT pg_temp.reservar('T-PROF2', 'A102', 50, 15, 17)$$,
    'reservada nesse horário');

SELECT pg_temp.teste_erro('4.4 Reserva que envolve a outra (13h-17h)',
    $$SELECT pg_temp.reservar('T-PROF2', 'A102', 50, 13, 17)$$,
    'reservada nesse horário');

SELECT pg_temp.teste_ok('4.5 Reserva colada DEPOIS (16h-18h) é aceita',
    $$SELECT pg_temp.reservar('T-ALUNO3', 'A102', 50, 16, 18)$$);

SELECT pg_temp.teste_ok('4.6 Reserva colada ANTES (12h-14h) é aceita',
    $$SELECT pg_temp.reservar('T-ALUNO4', 'A102', 50, 12, 14)$$);

SELECT pg_temp.teste_ok('4.7 Mesmo horário em OUTRA sala é aceito',
    $$SELECT pg_temp.reservar('T-PROF2', 'A103', 50, 14, 16)$$);

SELECT pg_temp.teste_ok('4.8 Mesma sala e mesmo horário em OUTRO dia é aceito',
    $$SELECT pg_temp.reservar('T-PROF2', 'A102', 51, 14, 16)$$);


-- =====================================================================
-- 5. LIMITE DE RESERVAS ATIVAS FUTURAS
-- =====================================================================

SELECT pg_temp.teste_ok('5.1 Aluno: 1ª reserva ativa',
    $$SELECT pg_temp.reservar('T-ALUNO1', 'A103', 60, 8, 10)$$);

SELECT pg_temp.teste_ok('5.2 Aluno: 2ª reserva ativa (no limite)',
    $$SELECT pg_temp.reservar('T-ALUNO1', 'B202', 61, 8, 10)$$);

SELECT pg_temp.teste_erro('5.3 Aluno: 3ª reserva ativa é recusada (limite 2)',
    $$SELECT pg_temp.reservar('T-ALUNO1', 'LAB01', 62, 8, 10)$$,
    'Limite de 2 reservas');

SELECT pg_temp.teste_ok('5.4 Cancelar uma reserva libera espaço no limite do aluno',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-ALUNO1', 'A103', 'ATIVA'), pg_temp.uid('T-ALUNO1'))$$);

SELECT pg_temp.teste_ok('5.5 Agora a 3ª tentativa do aluno funciona',
    $$SELECT pg_temp.reservar('T-ALUNO1', 'LAB01', 62, 8, 10)$$);

-- ATENÇÃO: o trigger usa limite 3 para professor, mas modelagem.md diz 5.
-- Se vocês trocarem o valor no trigger, ajuste aqui (trecho e quantidade).
SELECT pg_temp.teste_ok('5.6 Professor: 1ª reserva ativa',
    $$SELECT pg_temp.reservar('T-PROF1', 'A101', 63, 14, 16)$$);
SELECT pg_temp.teste_ok('5.7 Professor: 2ª reserva ativa',
    $$SELECT pg_temp.reservar('T-PROF1', 'A102', 64, 14, 16)$$);
SELECT pg_temp.teste_ok('5.8 Professor: 3ª reserva ativa (no limite)',
    $$SELECT pg_temp.reservar('T-PROF1', 'A103', 65, 14, 16)$$);
SELECT pg_temp.teste_erro('5.9 Professor: 4ª reserva ativa é recusada (limite 3)',
    $$SELECT pg_temp.reservar('T-PROF1', 'B201', 66, 14, 16)$$,
    'Limite de 3 reservas');


-- =====================================================================
-- 6. CANCELAMENTO
-- Cenário: T-ALUNO5 reserva LAB02, daqui a 65 dias, 14h-16h.
-- =====================================================================

SELECT pg_temp.teste_ok('6.1 Criar a reserva que será cancelada',
    $$SELECT pg_temp.reservar('T-ALUNO5', 'LAB02', 65, 14, 16)$$);

SELECT pg_temp.teste_erro('6.2 Reserva inexistente não pode ser cancelada',
    $$SELECT cancelar_reserva(999999, pg_temp.uid('T-ALUNO5'))$$,
    'não encontrada');

SELECT pg_temp.teste_erro('6.3 Só o dono pode cancelar',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-ALUNO5', 'LAB02', 'ATIVA'), pg_temp.uid('T-ALUNO2'))$$,
    'só pode ser cancelada');

SELECT pg_temp.teste_ok('6.4 O dono consegue cancelar',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-ALUNO5', 'LAB02', 'ATIVA'), pg_temp.uid('T-ALUNO5'))$$);

SELECT pg_temp.teste_verdade('6.5 O status passou a ser CANCELADA',
    $$SELECT pg_temp.id_res('T-ALUNO5', 'LAB02', 'CANCELADA') IS NOT NULL$$);

SELECT pg_temp.teste_erro('6.6 Cancelar de novo uma reserva já cancelada',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-ALUNO5', 'LAB02', 'CANCELADA'), pg_temp.uid('T-ALUNO5'))$$,
    'não está ativa');

SELECT pg_temp.teste_erro('6.7 Não dá para reativar uma reserva cancelada (UPDATE direto)',
    $$UPDATE reserva SET status = 'ATIVA' WHERE id_reserva = pg_temp.id_res('T-ALUNO5', 'LAB02', 'CANCELADA')$$,
    'Nao e permitido alterar o status');

SELECT pg_temp.teste_ok('6.8 O horário cancelado ficou livre para outra pessoa',
    $$SELECT pg_temp.reservar('T-ALUNO2', 'LAB02', 65, 14, 16)$$);

-- Para testar "cancelar reserva que já começou" precisamos de uma reserva
-- ATIVA no passado, que a trigger normalmente não deixa criar. Então
-- desligamos a trigger só para este insert e ligamos de novo em seguida.
ALTER TABLE reserva DISABLE TRIGGER trg_validar_reserva;

SELECT pg_temp.teste_ok('6.9 (preparação) inserir reserva ATIVA no passado, sem trigger',
    $$INSERT INTO reserva (id_usuario, id_sala, horario, qtd_pessoas, finalidade)
      VALUES (pg_temp.uid('T-ALUNO5'), pg_temp.sid('LAB03'), pg_temp.faixa(-1, 14, 16), 5, 'Reserva passada de teste')$$);

ALTER TABLE reserva ENABLE TRIGGER trg_validar_reserva;

SELECT pg_temp.teste_erro('6.10 Não se cancela reserva que já começou',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-ALUNO5', 'LAB03', 'ATIVA'), pg_temp.uid('T-ALUNO5'))$$,
    'depois do horário de inicio');


-- =====================================================================
-- 7. AUDITORIA (log_reserva)
-- =====================================================================

SELECT pg_temp.teste_verdade('7.1 Criar reserva gerou log INSERT',
    $$SELECT COUNT(*) = 1 FROM log_reserva
       WHERE operacao = 'INSERT' AND status_novo = 'ATIVA'
         AND id_reserva = pg_temp.id_res('T-ALUNO5', 'LAB02', 'CANCELADA')$$);

SELECT pg_temp.teste_verdade('7.2 Cancelar reserva gerou log UPDATE (ATIVA -> CANCELADA)',
    $$SELECT COUNT(*) = 1 FROM log_reserva
       WHERE operacao = 'UPDATE' AND status_anterior = 'ATIVA' AND status_novo = 'CANCELADA'
         AND observacao = 'Reserva cancelada'
         AND id_reserva = pg_temp.id_res('T-ALUNO5', 'LAB02', 'CANCELADA')$$);

SELECT pg_temp.teste_ok('7.3 (preparação) apagar a reserva passada de teste',
    $$DELETE FROM reserva WHERE id_reserva = pg_temp.id_res('T-ALUNO5', 'LAB03', 'ATIVA')$$);

-- Dentro da transação, CURRENT_TIMESTAMP é fixo, então o único DELETE
-- registrado com este horário é o que acabamos de fazer.
SELECT pg_temp.teste_verdade('7.4 Apagar reserva gerou log DELETE',
    $$SELECT COUNT(*) = 1 FROM log_reserva
       WHERE operacao = 'DELETE' AND observacao = 'Reserva excluida'
         AND registrado_em = CURRENT_TIMESTAMP$$);


-- =====================================================================
-- 8. TAXA DE OCUPAÇÃO (taxa_ocupacao) - conta feita à mão
-- Denominador: dias do mês x 14h (expediente 06h às 20h).
-- Sala LAB04, janeiro/2030 (31 dias -> 434h disponíveis):
--   reservas de 2h + 2h + 4h + 2h = 10h  ->  10 / 434 = 2,30%
-- Fevereiro/2030 (28 dias -> 392h): 1 reserva de 2h -> 2 / 392 = 0,51%
-- Março/2030: sem reservas -> 0
-- A reserva de 01/02 às 06h (Recife) tem que contar em FEVEREIRO.
-- =====================================================================

SELECT pg_temp.teste_ok('8.1 (preparação) reservas de janeiro/2030 na LAB04',
    $$SELECT criar_reserva(pg_temp.uid('T-PROF4'), pg_temp.sid('LAB04'),
          tstzrange('2030-01-10 14:00-03', '2030-01-10 16:00-03', '[)'), 5, 'Teste de taxa'),
        criar_reserva(pg_temp.uid('T-PROF4'), pg_temp.sid('LAB04'),
          tstzrange('2030-01-11 14:00-03', '2030-01-11 16:00-03', '[)'), 5, 'Teste de taxa'),
        criar_reserva(pg_temp.uid('T-PROF4'), pg_temp.sid('LAB04'),
          tstzrange('2030-01-12 08:00-03', '2030-01-12 12:00-03', '[)'), 5, 'Teste de taxa'),
        criar_reserva(pg_temp.uid('T-PROF5'), pg_temp.sid('LAB04'),
          tstzrange('2030-01-31 18:00-03', '2030-01-31 20:00-03', '[)'), 5, 'Teste de taxa'),
        criar_reserva(pg_temp.uid('T-PROF5'), pg_temp.sid('LAB04'),
          tstzrange('2030-02-01 06:00-03', '2030-02-01 08:00-03', '[)'), 5, 'Teste de taxa')$$);

SELECT pg_temp.teste_verdade('8.2 Taxa de janeiro/2030 = 2,30%',
    $$SELECT taxa_ocupacao(pg_temp.sid('LAB04'), DATE '2030-01-01') = 2.30$$);

SELECT pg_temp.teste_verdade('8.3 Taxa de fevereiro/2030 = 0,51% (reserva do dia 1º às 06h conta em fevereiro)',
    $$SELECT taxa_ocupacao(pg_temp.sid('LAB04'), DATE '2030-02-01') = 0.51$$);

SELECT pg_temp.teste_verdade('8.4 Taxa de março/2030 (sem reservas) = 0',
    $$SELECT taxa_ocupacao(pg_temp.sid('LAB04'), DATE '2030-03-01') = 0$$);

SELECT pg_temp.teste_verdade('8.5 Qualquer dia do mês serve de entrada (15/01/2030 = janeiro)',
    $$SELECT taxa_ocupacao(pg_temp.sid('LAB04'), DATE '2030-01-15') = 2.30$$);

-- id_res devolve a reserva mais recente do T-PROF5 na LAB04: a de 01/02.
SELECT pg_temp.teste_ok('8.6 (preparação) cancelar a reserva de 01/02/2030',
    $$SELECT cancelar_reserva(pg_temp.id_res('T-PROF5', 'LAB04', 'ATIVA'), pg_temp.uid('T-PROF5'))$$);

SELECT pg_temp.teste_verdade('8.7 Reserva cancelada não entra na taxa (fevereiro volta a 0)',
    $$SELECT taxa_ocupacao(pg_temp.sid('LAB04'), DATE '2030-02-01') = 0$$);

SELECT pg_temp.teste_erro('8.8 Sala inexistente na taxa',
    $$SELECT taxa_ocupacao(999999, DATE '2030-01-01')$$,
    'não encontrada');


-- =====================================================================
-- 9. VIEWS (a reserva criada no teste 4.1 tem que aparecer nelas)
-- =====================================================================

SELECT pg_temp.teste_verdade('9.1 v_agenda_dia mostra a reserva 14h-16h da A102',
    $$SELECT COUNT(*) = 1 FROM v_agenda_dia
       WHERE codigo_sala = 'A102' AND data = CURRENT_DATE + 50
         AND hora_inicio = TIME '14:00' AND hora_fim = TIME '16:00'
         AND responsavel = 'Aluno de Teste 2' AND status = 'ATIVA'$$);

SELECT pg_temp.teste_verdade('9.2 v_reservas_usuario mostra a reserva do T-ALUNO2',
    $$SELECT COUNT(*) >= 1 FROM v_reservas_usuario
       WHERE matricula = 'T-ALUNO2' AND codigo_sala = 'A102'$$);


-- =====================================================================
-- TESTES PENDENTES (regras que ainda NÃO estão implementadas no código)
-- Quando implementarem a "antecedência mínima de 1 hora" (regra 3 do
-- modelagem.md), tirem o comentário e ajustem o trecho da mensagem.
-- =====================================================================
-- SELECT pg_temp.teste_erro('Reserva começando daqui a 30 minutos',
--     $$SELECT criar_reserva(pg_temp.uid('T-ALUNO2'), pg_temp.sid('A101'),
--          tstzrange(now() + INTERVAL '30 minutes', now() + INTERVAL '90 minutes', '[)'), 5, 'Teste')$$,
--     'antecedencia');


-- =====================================================================
-- RESULTADO FINAL
-- =====================================================================

\o
SELECT id AS n,
       CASE WHEN passou THEN 'PASSOU' ELSE 'FALHOU' END AS resultado,
       descricao
FROM resultado_teste
ORDER BY id;

SELECT COUNT(*)                          AS total,
       COUNT(*) FILTER (WHERE passou)     AS passaram,
       COUNT(*) FILTER (WHERE NOT passou) AS falharam
FROM resultado_teste;

-- Desfaz TUDO que o teste criou (usuários de teste, reservas, logs...).
ROLLBACK;