CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE status_reserva AS ENUM ('ATIVA', 'CANCELADA', 'CONCLUIDA');

CREATE TABLE usuario (
    id_usuario INT GENERATED ALWAYS AS IDENTITY, -- troquei serial por identity, pois não permite inserção manual de id
    nome       VARCHAR(120) NOT NULL,
    matricula  VARCHAR(20)  NOT NULL,
    email      VARCHAR(120) NOT NULL,
    ocupacao   VARCHAR(20)  NOT NULL,
    ativo      BOOLEAN      NOT NULL DEFAULT TRUE,
    criado_em  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_usuario           PRIMARY KEY (id_usuario),
    CONSTRAINT uk_usuario_matricula UNIQUE (matricula),
    CONSTRAINT uk_usuario_email     UNIQUE (email),
    CONSTRAINT ck_usuario_ocupacao  CHECK (ocupacao IN ('ALUNO', 'PROFESSOR')),
    CONSTRAINT ck_usuario_nome      CHECK (LENGTH(TRIM(nome)) >= 3),
    CONSTRAINT ck_usuario_matricula CHECK (LENGTH(TRIM(matricula)) >= 3),
    CONSTRAINT ck_usuario_email     CHECK (email LIKE '%@%.%')  -- checa se o email tem @ e . alguma coisa
);

CREATE TABLE sala (
    id_sala    INT GENERATED ALWAYS AS IDENTITY, -- troquei serial por identity, pois não permite inserção manual de id
    codigo     VARCHAR(20)  NOT NULL,
    nome       VARCHAR(100) NOT NULL,
    bloco      VARCHAR(50)  NOT NULL,
    capacidade INT          NOT NULL,
    tipo       VARCHAR(20)  NOT NULL,
    ativa      BOOLEAN      NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_sala            PRIMARY KEY (id_sala),
    CONSTRAINT uk_sala_codigo     UNIQUE (codigo),
    CONSTRAINT ck_sala_codigo     CHECK (LENGTH(TRIM(codigo)) >= 3),
    CONSTRAINT ck_sala_nome       CHECK (LENGTH(TRIM(nome)) >= 3),
    CONSTRAINT ck_sala_bloco      CHECK (LENGTH(TRIM(bloco)) >= 1),
    CONSTRAINT ck_sala_capacidade CHECK (capacidade > 0),
    CONSTRAINT ck_sala_tipo       CHECK (tipo IN ('SALA_AULA', 'LABORATORIO', 'AUDITORIO'))

);

CREATE TABLE reserva (
    id_reserva  INT GENERATED ALWAYS AS IDENTITY,
    id_usuario  INT            NOT NULL,
    id_sala     INT            NOT NULL,
    horario     TSTZRANGE      NOT NULL,
    status      STATUS_RESERVA NOT NULL DEFAULT 'ATIVA',
    qtd_pessoas INT            NOT NULL,
    finalidade  VARCHAR(150)   NOT NULL,
    criado_em   TIMESTAMPTZ    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_reserva                  PRIMARY KEY (id_reserva),
    CONSTRAINT fk_reserva_usuario          FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON DELETE RESTRICT, -- impede exclusão de usuario ligado a uma reserva
    CONSTRAINT fk_reserva_sala             FOREIGN KEY (id_sala) REFERENCES sala (id_sala) ON DELETE RESTRICT, -- impede exclusão de sala ligada a reserva
    CONSTRAINT ck_reserva_qtd_pessoas      CHECK (qtd_pessoas > 0),
    CONSTRAINT ck_reserva_finalidade       CHECK (LENGTH(TRIM(finalidade)) >= 3),
    CONSTRAINT ck_reserva_horario_valido   CHECK (NOT ISEMPTY(horario) AND NOT LOWER_INF(horario) AND NOT UPPER_INF(horario)),-- o horário pode vir com um valor vazio, e sem começo ou fim
    CONSTRAINT ck_reserva_horario_formato  CHECK (LOWER_INC(horario) AND NOT UPPER_INC(horario)), -- o horario deve ser incluido no começo e não incluido no final
    CONSTRAINT ck_reserva_horario_duracao  CHECK (UPPER(horario) - LOWER(horario) <= INTERVAL '4 hours'), -- duraçao deve ser menor ou igual a 4 horas
    CONSTRAINT ck_reserva_horario_funcion  CHECK ((LOWER(horario) AT TIME ZONE 'America/Recife')::date = (UPPER(horario) AT TIME ZONE 'America/Recife')::date  
                                                 AND (LOWER(horario) AT TIME ZONE 'America/Recife')::time >= TIME '06:00'
                                                 AND (UPPER(horario) AT TIME ZONE 'America/Recife')::time   <= TIME '20:00'), -- ::date pega a data e ::time pega o horário
    CONSTRAINT ex_reserva_horario_conflito EXCLUDE USING gist (id_sala WITH=, horario WITH &&) WHERE (status = 'ATIVA')                                              
);

CREATE TABLE log_reserva (
    id_log          INT GENERATED ALWAYS AS IDENTITY,
    id_reserva      INT            NOT NULL, -- Não é chave estrangeira, pois o log precisa existir mesmo com a reserva apagada
    operacao        VARCHAR(6)     NOT NULL,
    status_anterior STATUS_RESERVA, -- INSERT não tem status anterior por isso pode ser NULL
    status_novo     STATUS_RESERVA, -- DELETE não tem status novo por isso pode ser NULL
    usuario_banco   VARCHAR(50)    NOT NULL DEFAULT CURRENT_USER,
    registrado_em   TIMESTAMPTZ    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    observacao      VARCHAR(50),

    CONSTRAINT pk_log          PRIMARY KEY (id_log),
    CONSTRAINT ck_log_operacao CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE'))
);

CREATE TABLE recurso (
    id_recurso INT GENERATED ALWAYS AS IDENTITY,
    nome       VARCHAR(50) NOT NULL,
    descricao  TEXT,

    CONSTRAINT pk_recurso      PRIMARY KEY (id_recurso),
    CONSTRAINT uk_recurso_nome UNIQUE (nome),
    CONSTRAINT ck_recurso_nome CHECK (LENGTH(TRIM(nome)) >= 1)
);

CREATE TABLE sala_recurso (
    id_sala    INT NOT NULL,
    id_recurso INT NOT NULL,
    quantidade INT NOT NULL,

    CONSTRAINT pk_sala_recurso            PRIMARY KEY (id_sala, id_recurso),
    CONSTRAINT fk_sala_recurso_sala       FOREIGN KEY (id_sala) REFERENCES sala (id_sala) ON DELETE CASCADE, -- se uma sala for excluída os vinculos em sala_recurso somem também
    CONSTRAINT fk_sala_recurso_recurso    FOREIGN KEY (id_recurso) REFERENCES recurso (id_recurso) ON DELETE RESTRICT, -- se tentarem apagar algum recurso vinculado, o banco bloqueia
    CONSTRAINT ck_sala_recurso_quantidade CHECK (quantidade > 0)
);