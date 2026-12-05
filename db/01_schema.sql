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