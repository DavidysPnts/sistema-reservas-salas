CREATE TABLE usuario (
    id_usuario SERIAL,
    nome       VARCHAR(120) NOT NULL,
    matricula  VARCHAR(20)  NOT NULL,
    email      VARCHAR(120) NOT NULL,
    ocupacao   VARCHAR(20)  NOT NULL,
    ativo      BOOLEAN      NOT NULL DEFAULT TRUE,
    criado_em  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_usuario           PRIMARY KEY (id_usuario),
    CONSTRAINT uk_usuario_matricula UNIQUE (matricula),
    CONSTRAINT uk_usuario_email     UNIQUE (email),
    CONSTRAINT ck_usuario_ocupacao  CHECK (ocupacao IN ('ALUNO', 'PROFESSOR')),
    CONSTRAINT ck_usuario_nome      CHECK (LENGTH(TRIM(nome)) >= 3)
);

CREATE TABLE sala (
    id_sala    SERIAL,
    codigo     VARCHAR(20)  NOT NULL,
    nome       VARCHAR(100) NOT NULL,
    bloco      VARCHAR(50)  NOT NULL,
    capacidade INT          NOT NULL,
    tipo       VARCHAR(20)  NOT NULL,
    ativa      BOOLEAN      NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_sala            PRIMARY KEY (id_sala),
    CONSTRAINT uk_sala_codigo     UNIQUE (codigo),
    CONSTRAINT ck_sala_capacidade CHECK (capacidade > 0),
    CONSTRAINT ck_sala_tipo       CHECK (tipo IN ('SALA_AULA', 'LABORATORIO', 'AUDITORIO'))
);