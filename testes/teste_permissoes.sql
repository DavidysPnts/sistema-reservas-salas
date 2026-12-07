-- =====================================================================
-- testes/teste_permissoes.sql
-- Mostra o que a role app_reservas PODE e NÃO PODE fazer.
--
-- Como rodar (com o usuário DONO do banco, com o banco já montado):
--     psql -d reservas -f testes/teste_permissoes.sql
--
-- Em vez de entrar com a senha da app_reservas, usamos SET ROLE: o dono
-- "veste" a role app_reservas por um tempo, e tudo o que for executado
-- depois vale com as permissões dela.
--
-- Cada bloco diz o que se espera. Onde aparecer ERROR: é PROPOSITAL,
-- é o banco negando o acesso.
--
-- Não suja o banco: tudo roda numa transação que termina em ROLLBACK.
-- O comando \set ON_ERROR_ROLLBACK on faz o psql desfazer só o comando
-- que deu erro, para o resto da transação continuar valendo.
-- =====================================================================

\set ON_ERROR_ROLLBACK on
BEGIN;

-- Antes de "virar" a app_reservas, guardamos alguns ids em variáveis do
-- psql (a app_reservas não consegue ler as tabelas para descobri-los).
-- \gset guarda o resultado da consulta na variável com o nome da coluna.
SELECT id_usuario AS u_aluno FROM usuario WHERE matricula = '2026004' \gset
SELECT id_usuario AS u_inativo FROM usuario WHERE matricula = '2026017' \gset
SELECT id_sala    AS s_a102  FROM sala    WHERE codigo = 'A102' \gset

SET ROLE app_reservas;

\echo
\echo '=== Quem sou eu agora? (esperado: app_reservas)'
SELECT current_user;


-- =====================================================================
\echo
\echo '#####  PARTE 1: o que a app_reservas NÃO pode fazer  #####'
-- =====================================================================

\echo
\echo '=== 1.1 SELECT direto nas tabelas (esperado: ERROR permission denied)'
SELECT * FROM reserva LIMIT 1;
SELECT * FROM usuario LIMIT 1;
SELECT * FROM sala LIMIT 1;
SELECT * FROM recurso LIMIT 1;
SELECT * FROM sala_recurso LIMIT 1;

\echo
\echo '=== 1.2 Escrever direto na tabela reserva (esperado: ERROR permission denied)'
INSERT INTO reserva (id_usuario, id_sala, horario, qtd_pessoas, finalidade)
VALUES (1, 1, tstzrange(now() + interval '30 days', now() + interval '30 days 2 hours', '[)'), 5, 'Tentativa de burlar');
UPDATE reserva SET status = 'CANCELADA';
DELETE FROM reserva;
TRUNCATE reserva;

\echo
\echo '=== 1.3 Ler ou alterar o LOG de auditoria (esperado: ERROR permission denied em todos)'
SELECT * FROM log_reserva LIMIT 1;
INSERT INTO log_reserva (id_reserva, operacao) VALUES (1, 'INSERT');
UPDATE log_reserva SET observacao = 'adulterado';
DELETE FROM log_reserva;

\echo
\echo '=== 1.4 Chamar diretamente as funções das triggers (esperado: ERROR permission denied)'
SELECT fn_validar_reserva();
SELECT fn_auditar_reserva();

\echo
\echo '=== 1.5 Criar ou apagar objetos (esperado: ERROR permission denied / must be owner)'
CREATE TABLE tabela_intrusa (id INT);
DROP TABLE reserva;
DROP VIEW v_agenda_dia;


-- =====================================================================
\echo
\echo '#####  PARTE 2: o que a app_reservas PODE fazer  #####'
-- =====================================================================

\echo
\echo '=== 2.1 SELECT nas views e na materialized view (esperado: linhas aparecem, sem erro)'
SELECT codigo_sala, data, hora_inicio, hora_fim, responsavel, status
FROM v_agenda_dia ORDER BY data, hora_inicio LIMIT 3;

SELECT nome_usuario, codigo_sala, data, status
FROM v_reservas_usuario WHERE matricula = '2026001' ORDER BY data DESC LIMIT 3;

SELECT codigo_sala, mes, dias_usados
FROM mv_ocupacao_mensal ORDER BY mes DESC, dias_usados DESC LIMIT 3;

\echo
\echo '=== 2.2 criar_reserva funciona, mesmo sem acesso à tabela (esperado: devolve um id)'
-- Funciona por causa do SECURITY DEFINER: a function roda com os
-- privilégios do DONO, não da app_reservas.
SELECT criar_reserva(:u_aluno, :s_a102,
    tstzrange((CURRENT_DATE + 80 + TIME '14:00') AT TIME ZONE 'America/Recife',
              (CURRENT_DATE + 80 + TIME '16:00') AT TIME ZONE 'America/Recife', '[)'),
    5, 'Teste de permissao') AS id_reserva_criada \gset

\echo 'Reserva criada com o id:' :id_reserva_criada

\echo
\echo '=== 2.3 A reserva nova aparece na view (esperado: 1 linha)'
SELECT codigo_sala, data, hora_inicio, hora_fim, responsavel, status
FROM v_agenda_dia WHERE id_reserva = :id_reserva_criada;

\echo
\echo '=== 2.4 cancelar_reserva funciona (esperado: 1 linha, sem erro)'
SELECT cancelar_reserva(:id_reserva_criada, :u_aluno);

SELECT status FROM v_agenda_dia WHERE id_reserva = :id_reserva_criada;

\echo
\echo '=== 2.5 taxa_ocupacao funciona (esperado: um número)'
SELECT taxa_ocupacao(:s_a102, CURRENT_DATE) AS taxa_percentual;

\echo
\echo '=== 2.6 Os erros das regras chegam legíveis (esperado: ERROR com a mensagem do banco)'
-- Usuário inativo: a mensagem vem do RAISE EXCEPTION da trigger.
SELECT criar_reserva(:u_inativo, :s_a102,
    tstzrange((CURRENT_DATE + 80 + TIME '10:00') AT TIME ZONE 'America/Recife',
              (CURRENT_DATE + 80 + TIME '12:00') AT TIME ZONE 'America/Recife', '[)'),
    5, 'Teste de usuario inativo');


-- =====================================================================
\echo
\echo '#####  PARTE 3: a auditoria funcionou, mesmo a app não podendo mexer no log  #####'
-- =====================================================================

-- Voltamos a ser o dono para poder ler o log.
RESET ROLE;

\echo
\echo '=== 3.1 Log da reserva criada e cancelada pela app (esperado: INSERT e UPDATE)'
SELECT operacao, status_anterior, status_novo, observacao, usuario_banco
FROM log_reserva WHERE id_reserva = :id_reserva_criada ORDER BY id_log;

-- OBSERVAÇÃO PARA A ORAL: a coluna usuario_banco mostra o DONO (e não
-- app_reservas), porque as functions são SECURITY DEFINER e o DEFAULT da
-- coluna é CURRENT_USER. Se quiserem registrar quem realmente conectou,
-- pesquisem a diferença entre CURRENT_USER e SESSION_USER.

-- Desfaz tudo (reserva de teste, log, e o SET ROLE).
ROLLBACK;