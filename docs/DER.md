# Modelagem de Dados (DER) e Normalização (3FN)

## 1. Modelo Conceitual (DER)

![Diagrama Conceitual](./conceitual.png)

**Relacionamentos e Cardinalidades:**
- **USUARIO** `(1,N)` — *realiza* — `(1,1)` **RESERVA**
- **SALA** `(1,N)` — *recebe* — `(1,1)` **RESERVA**
- **SALA** `(0,N)` — *possui* — `(0,N)` **RECURSO** *(atributo associativo: `quantidade`)*
- **LOG_RESERVA**: entidade de auditoria histórica das operações em `RESERVA` (sem FK rígida para preservar logs após exclusões).

---

## 2. Modelo Lógico (Tabelas Relacionais)
```mermaid
erDiagram
    USUARIO ||--o{ RESERVA : "realiza (id_usuario)"
    SALA ||--o{ RESERVA : "recebe (id_sala)"
    SALA ||--o{ SALA_RECURSO : "possui (id_sala)"
    RECURSO ||--o{ SALA_RECURSO : "compoe (id_recurso)"
    RESERVA ||..|{ LOG_RESERVA : "registra (sem FK)"

    USUARIO {
        int id_usuario PK
        varchar nome
        varchar matricula UK
        varchar email UK
        varchar ocupacao
        boolean ativo
        timestamptz criado_em
    }

    SALA {
        int id_sala PK
        varchar codigo UK
        varchar nome
        varchar bloco
        int capacidade
        varchar tipo
        boolean ativa
    }

    RESERVA {
        int id_reserva PK
        int id_usuario FK
        int id_sala FK
        tstzrange horario
        status_reserva status
        int qtd_pessoas
        varchar finalidade
        timestamptz criado_em
    }

    RECURSO {
        int id_recurso PK
        varchar nome UK
        text descricao
    }

    SALA_RECURSO {
        int id_sala PK, FK
        int id_recurso PK, FK
        int quantidade
    }

    LOG_RESERVA {
        int id_log PK
        int id_reserva
        varchar operacao
        status_reserva status_anterior
        status_novo
        varchar usuario_banco
        timestamptz registrado_em
        varchar observacao
    }
```

- **`usuario`** (`id_usuario` **PK**, `nome`, `matricula` **UK**, `email` **UK**, `ocupacao`, `ativo`, `criado_em`)
- **`sala`** (`id_sala` **PK**, `codigo` **UK**, `nome`, `bloco`, `capacidade`, `tipo`, `ativa`)
- **`reserva`** (`id_reserva` **PK**, `id_usuario` **FK → usuario**, `id_sala` **FK → sala**, `horario` *TSTZRANGE*, `status`, `qtd_pessoas`, `finalidade`, `criado_em`)
- **`recurso`** (`id_recurso` **PK**, `nome` **UK**, `descricao`)
- **`sala_recurso`** (`id_sala` **PK, FK → sala**, `id_recurso` **PK, FK → recurso**, `quantidade`)
- **`log_reserva`** (`id_log` **PK**, `id_reserva`, `operacao`, `status_anterior`, `status_novo`, `usuario_banco`, `registrado_em`, `observacao`)

---

## 3. Justificativa da Terceira Forma Normal (3FN)

- **1FN (Atomicidade):** Todos os atributos possuem valores atômicos e indivisíveis, sem grupos repetitivos ou colunas multivaloradas. Os recursos das salas foram separados em `recurso` e `sala_recurso`, e `horario` utiliza o tipo contínuo `TSTZRANGE`.
- **2FN (Sem Dependência Parcial):** Estando na 1FN, nenhum atributo não-chave depende apenas de parte da chave primária. Nas tabelas com chave simples, isso é imediato. Na única tabela com chave composta (`sala_recurso`, PK `(id_sala, id_recurso)`), o atributo `quantidade` depende da chave inteira.
- **3FN (Sem Dependência Transitiva):** Estando na 2FN, nenhum atributo não-chave determina outro atributo não-chave. Todos os atributos não-chave em `usuario`, `sala`, `reserva`, `recurso`, `sala_recurso` e `log_reserva` dependem direta e exclusivamente de suas respectivas chaves primárias, sem replicação de dados entre entidades.
