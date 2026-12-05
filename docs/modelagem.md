# Modelagem de Dados, Decisões de Projeto e Normalização (3FN)

Este documento consolida as decisões de escopo, as regras de negócio, os modelos Conceitual e Lógico, as funcionalidades previstas e a justificativa formal de que o esquema relacional do **Sistema de Reserva de Salas e Laboratórios** encontra-se na **Terceira Forma Normal (3FN)**.

---

## 1. Decisões de Escopo e Arquitetura

### 1.1 Problema Avaliado: Aulas Regulares vs. Reservas Extras
* **Questão levantada:** Assumindo que a instituição modelada é uma faculdade, o banco de dados deveria armazenar também as reservas fixas usadas para aulas das disciplinas regulares (cada aula sendo uma linha), ou apenas reservas extras/avulsas?
* **Alternativa considerada (Expansão Futura):** Criar uma tabela fixa de grade curricular (já que as disciplinas não se alteram ao longo do período letivo), contendo os horários fixos bloqueados:
  * `disciplinas` (**<u>id_disciplina</u>**, `dia_semana` inteiro de 2 a 6 ou nome do dia, `horario`, `id_sala`*).
* **Decisão consolidada (MVP / Versão Atual):** Implementar o núcleo transacional de reservas avulsas/extras, garantindo robustez total nas regras de negócio, integridade temporal, concorrência e auditoria no PostgreSQL. A tabela fixa de `disciplinas` fica documentada como evolução futura caso haja tempo hábil após a entrega dos requisitos obrigatórios.

---

## 2. Regras de Negócio

1. **Não sobreposição de horários:** Uma reserva não pode ser feita se já houver outra reserva `ATIVA` na mesma sala, na mesma data e com horários que se sobreponham. No caso de duas reservas seguidas, **é permitido** que o término de uma coincida exatamente com o começo da outra (intervalo semiaberto `[início, fim)`, ex.: `08:00–10:00` e `10:00–12:00`).
2. **Limitação de quantidade de reservas ativas e duração por ocupação:**
   * **Aluno:** limite máximo de **2 reservas ativas** simultâneas e duração máxima de **2 horas** por reserva.
   * **Professor:** limite máximo de **5 reservas ativas** simultâneas e duração máxima de **4 horas** por reserva.
3. **Janela temporal e antecedência mínima:** Uma reserva `ATIVA` só pode ser feita para uma data/horário futuro (nunca para o passado) e exige **antecedência mínima de 1 hora** em relação ao momento da solicitação.
4. **Horário de funcionamento da instituição:** Todas as reservas devem iniciar e terminar dentro do expediente institucional (**06:00 às 20:00**), no mesmo dia.
5. **Duração máxima global:** Nenhuma reserva pode ultrapassar **4 horas** de duração.
6. **Capacidade física e disponibilidade:** A quantidade de participantes não pode exceder a capacidade da sala, e tanto o usuário quanto a sala devem estar ativos (`ativo = TRUE` / `ativa = TRUE`).
7. **Permissão de cancelamento:** Apenas o próprio usuário que realizou a reserva pode cancelá-la.
8. **Auditoria obrigatória:** Toda inserção, alteração ou remoção na tabela `reserva` deve ser registrada automaticamente na tabela `log_reserva`.

---

## 3. Funcionalidades da Aplicação ("Casca" sem ORM)

A aplicação externa atua apenas como interface de chamada e exibição, delegando todas as validações ao PostgreSQL:
1. **Listar a agenda de uma sala em um dia** (consulta à view `v_agenda_dia`).
2. **Criar reserva** (chamada transacional à function `criar_reserva(...)`).
3. **Cancelar reserva** (chamada à function `cancelar_reserva(...)`).
4. **Exibir relatório de ocupação por sala no mês** (consulta à view/materialized view de ocupação mensal).

---

## 4. Modelo Conceitual (DER — Notação de Peter Chen)

* **Entidades Fortes:** `USUARIO`, `SALA`, `RECURSO`, `RESERVA` e `LOG_RESERVA` (possuem identificador próprio).
* **Atributos Identificadores:** Representados por `PK` no diagrama abaixo (atributos simples e monovalorados).

```mermaid
erDiagram
    USUARIO ||--o{ RESERVA : "realiza"
    SALA ||--o{ RESERVA : "possui"
    SALA ||--o{ SALA_RECURSO : "contem"
    RECURSO ||--o{ SALA_RECURSO : "compoe"
    RESERVA ||--o{ LOG_RESERVA : "gera_auditoria"

    USUARIO {
        int id_usuario PK
        varchar nome
        varchar matricula
        email_institucional email
        tipo_ocupacao ocupacao
        boolean ativo
        timestamptz criado_em
    }

    SALA {
        int id_sala PK
        varchar codigo
        varchar nome
        varchar bloco
        int capacidade
        tipo_sala tipo
        boolean ativa
    }

    RECURSO {
        int id_recurso PK
        varchar nome
        text descricao
    }

    SALA_RECURSO {
        int id_sala PK, FK
        int id_recurso PK, FK
        int quantidade
    }

    RESERVA {
        int id_reserva PK
        int id_sala FK
        int id_usuario FK
        tstzrange periodo
        varchar finalidade
        int qtd_participantes
        status_reserva status
        timestamptz criado_em
    }

    LOG_RESERVA {
        int id_log PK
        int id_reserva
        varchar operacao
        status_reserva status_anterior
        status_reserva status_novo
        name usuario_banco
        timestamptz registrado_em
        text observacao
    }