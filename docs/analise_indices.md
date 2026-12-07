# Análise de Desempenho com Índices (`EXPLAIN ANALYZE`)

Comparativo do plano de execução de duas consultas na tabela `reserva` antes e depois da criação de dois índices (`idx_reserva_usuario_status` e `idx_reserva_inicio_status`), com estatísticas atualizadas via `ANALYZE`.

## Antes dos índices

![EXPLAIN ANALYZE sem índices](sem_indice.png)

Sem índices adequados, o PostgreSQL realiza **Seq Scan** (leitura sequencial completa da tabela `reserva`, lendo `300` buffers em ambas as consultas):

- **Consulta 1** (reservas concluídas de um usuário, ordenadas por `lower(horario) DESC`): remove `25.085` linhas no filtro e executa em **`3.568 ms`**.
- **Consulta 2** (contagem por `id_sala` para reservas ativas/concluídas em junho/2026): remove `25.551` linhas no filtro, precisa ordenar (`Sort`) antes de agrupar (`GroupAggregate`) e executa em **`7.391 ms`**.

## Depois dos índices

![EXPLAIN ANALYZE com índices](com_indice.png)

Com os índices `idx_reserva_usuario_status` e `idx_reserva_inicio_status`, o PostgreSQL passa a usar **Bitmap Index Scan** + **Bitmap Heap Scan**:

- **Consulta 1**: acessa diretamente as `1.226` linhas relevantes pelo índice `idx_reserva_usuario_status`, sem descartar linhas no filtro. O tempo cai de `3.568 ms` para **`1.222 ms`** (~2,9x mais rápida).
- **Consulta 2**: filtra o intervalo de datas pelo índice `idx_reserva_inicio_status`, lê apenas `10` buffers de heap (antes eram `300`) e substitui `Sort + GroupAggregate` por `HashAggregate`. O tempo cai de `7.391 ms` para **`0.345 ms`** (~21x mais rápida).
