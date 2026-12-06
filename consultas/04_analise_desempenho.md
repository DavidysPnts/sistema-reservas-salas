# Consultas Analíticas, Índices e Análise de Desempenho

Este documento apresenta as 5 consultas analíticas, os 2 índices de otimização e o benchmark comparativo via `EXPLAIN (ANALYZE, BUFFERS)`.

---

## 1. Consultas Analíticas (`01_consultas_analiticas.sql`)

| # | Consulta | Objetivo Analítico |
| :- | :--- | :--- |
| **1** | Ranking de utilização das salas por bloco | Ranquear as salas mais reservadas dentro de cada bloco considerando total de reservas válidas (`ATIVA` e `CONCLUIDA`) e horas acumuladas. |
| **2** | Salas com alta demanda e lotação ≥ 50% | Identificar ambientes com volume mínimo de 500 reservas históricas e ocupação média igual ou superior a 50% da capacidade física. |
| **3** | Usuários acima da média institucional | Detectar os usuários cuja soma total de horas reservadas supera a média global de horas por usuário da instituição. |
| **4** | Evolução mensal (MoM) por tipo de sala | Avaliar a sazonalidade mensal das reservas e calcular a variação percentual em relação ao mês imediatamente anterior por categoria de sala. |
| **5** | Inventário de recursos em salas sem cancelamentos | Listar os equipamentos cadastrados nas salas ativas que mantêm histórico limpo (nenhuma reserva com status `CANCELADA`). |

---

## 2. Índices de Otimização (`02_indices.sql`)

1. **`idx_reserva_usuario_status`** (`ON reserva (id_usuario, status)`): Índice composto para acelerar consultas de histórico e filtragem por usuário e situação da reserva.
2. **`idx_reserva_inicio_status`** (`ON reserva (LOWER(horario), status)`): Índice funcional sobre o limite inferior do intervalo `TSTZRANGE`, permitindo buscas rápidas por janelas temporais sem varredura completa da tabela.

---

## 3. Comparação `EXPLAIN (ANALYZE, BUFFERS)` (`03_explain_analyze.sql`)

Massa de dados testada: **12.727 registros** na tabela `reserva`.

### Cenário A — Histórico de reservas concluídas por usuário (`id_usuario = 5 AND status = 'CONCLUIDA'`)

| Métrica | Antes (Sem Índice) | Depois (`idx_reserva_usuario_status`) | Ganho / Impacto |
| :--- | :--- | :--- | :--- |
| **Plano de Acesso** | `Seq Scan on reserva` | `Bitmap Index Scan` + `Bitmap Heap Scan` | Elimina varredura sequencial da tabela |
| **Custo Estimado** | `365.65 .. 367.18` | `194.43 .. 195.96` | **-46,8%** no custo estimado |
| **Linhas Descartadas (`Rows Removed`)** | `12.112` linhas lidas e descartadas | `0` linhas descartadas no índice | Leitura cirúrgica das 615 linhas |
| **Tempo de Acesso aos Dados** | `0.489 ms` (`Seq Scan`) | `0.051 ms` (`Bitmap Index Scan`) | **-89,6%** no tempo de localização |

### Cenário B — Agregação mensal por janela de início (`LOWER(horario)` em junho/2026)

| Métrica | Antes (Sem Índice) | Depois (`idx_reserva_inicio_status`) | Ganho / Impacto |
| :--- | :--- | :--- | :--- |
| **Plano de Acesso** | `Seq Scan` + `Sort` + `GroupAggregate` | `Bitmap Index Scan` + `HashAggregate` | Elimina `Seq Scan` e ordenação em memória |
| **Custo Estimado** | `433.24 .. 433.99` | `209.28 .. 209.40` | **-51,7%** no custo estimado |
| **Linhas Descartadas (`Rows Removed`)** | `11.462` linhas lidas e descartadas | `15` linhas descartadas (canceladas no mês) | Acesso direto às 1.280 linhas do mês |
| **Buffers Lidos (`shared hit + read`)** | `145` páginas | `19` páginas (`15 hit + 4 read`) | **-86,9%** de I/O em páginas |
| **Tempo de Execução (`Execution Time`)** | `2.026 ms` | `0.535 ms` | **-73,6%** (3,8x mais rápido) |

### Análise Técnica dos Resultados
* No **Cenário A**, sem índice o PostgreSQL precisou varrer todas as 12.727 linhas da tabela `reserva` e descartar 12.112 registros (`Rows Removed by Filter`) para encontrar as 615 reservas do usuário. Com o índice composto `idx_reserva_usuario_status`, o planejador localizou diretamente os ponteiros correspondentes em `0.051 ms`, derrubando o custo estimado em `46,8%` (em bases maiores onde os dados não cabem integralmente no cache em memória, esse ganho se reflete diretamente no tempo total de parede).
* No **Cenário B**, a expressão `LOWER(horario)` impedia o uso de índices convencionais sobre a coluna `TSTZRANGE`. A criação do índice funcional `idx_reserva_inicio_status` reduziu a leitura de blocos de `145` para apenas `19` páginas (`-86,9%`), eliminou o nó de ordenação (`Sort`) e permitiu a agregação em hash (`HashAggregate`), reduzindo o tempo de execução de `2.026 ms` para `0.535 ms`.