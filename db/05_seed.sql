-- USUARIOS (22)
INSERT INTO usuario (nome, matricula, email, ocupacao) VALUES
    ('Ana Souza',                  '2026001', 'ana.souza@faculdade.edu',      'ALUNO'),
    ('Bruno Lima',                 'P001',    'bruno.lima@faculdade.edu',     'PROFESSOR'),
    ('Carla Mendes',               '2026002', 'carla.mendes@faculdade.edu',   'ALUNO'),
    ('Diego Ferreira',             '2026003', 'diego.ferreira@faculdade.edu', 'ALUNO'),
    ('Eduarda Nunes',              '2026004', 'eduarda.nunes@faculdade.edu',  'ALUNO'),
    ('Hermenegildo Tavares',       'P002',    'hermenegildo@faculdade.edu',   'PROFESSOR'),
    ('Gabriela Torres',            '2026005', 'gabi.torres@faculdade.edu',    'ALUNO'),
    ('Heitor Cavalcanti',          '2026006', 'heitor.cav@faculdade.edu',     'ALUNO'),
    ('Isabela Rocha',              '2026007', 'isabela.rocha@faculdade.edu',  'ALUNO'),
    ('João Pedro Batista',         '2026008', 'joao.batista@faculdade.edu',   'ALUNO'),
    ('Karina Albuquerque',         'P003',    'karina.alb@faculdade.edu',     'PROFESSOR'),
    ('Lucas Marinho',              '2026009', 'lucas.marinho@faculdade.edu',  'ALUNO'),
    ('Mariana Duarte',             '2026010', 'mariana.duarte@faculdade.edu', 'ALUNO'),
    ('Epaminondas Cardoso',        'P004',    'epaminondas@faculdade.edu',    'PROFESSOR'),
    ('Otávio Calado',              '2026011', 'otavio.calado@faculdade.edu',  'ALUNO'),
    ('Paula Queiroz',              '2026012', 'paula.queiroz@faculdade.edu',  'ALUNO'),
    ('Rafael Bezerra',             '2026013', 'rafael.bezerra@faculdade.edu', 'ALUNO'),
    ('Sabrina Lins',               '2026014', 'sabrina.lins@faculdade.edu',   'ALUNO'),
    ('Tiago Medeiros',             '2026015', 'tiago.medeiros@faculdade.edu', 'ALUNO'),
    ('Úrsula Farias',              'P005',    'ursula.farias@faculdade.edu',  'PROFESSOR'),
    ('Vitor Gouveia',              '2026016', 'vitor.gouveia@faculdade.edu',  'ALUNO'),
    ('Wellington Paiva',           '2026017', 'wellington.paiva@faculdade.edu', 'ALUNO');

-- SALAS (13)
INSERT INTO sala (codigo, nome, bloco, capacidade, tipo) VALUES
    ('A101',  'Sala 101',                        'A', 40,  'SALA_AULA'),
    ('A102',  'Sala 102',                        'A', 35,  'SALA_AULA'),
    ('A103',  'Sala 103',                        'A', 30,  'SALA_AULA'),
    ('B201',  'Sala 201',                        'B', 45,  'SALA_AULA'),
    ('B202',  'Sala 202',                        'B', 30,  'SALA_AULA'),
    ('LAB01', 'Laboratório de Informática 1',    'C', 25,  'LABORATORIO'),
    ('LAB02', 'Laboratório de Informática 2',    'C', 25,  'LABORATORIO'),
    ('LAB03', 'Laboratório de Redes',            'C', 20,  'LABORATORIO'),
    ('LAB04', 'Laboratório de Física',           'C', 20,  'LABORATORIO'),
    ('LAB05', 'Laboratório de Química',          'C', 18,  'LABORATORIO'),
    ('AUD01', 'Auditório Principal',             'D', 200, 'AUDITORIO'),
    ('AUD02', 'Mini Auditório',                  'D', 80,  'AUDITORIO'),
    ('B301',  'Sala 301 (em reforma)',           'B', 40,  'SALA_AULA');

-- RECURSOS (7)
INSERT INTO recurso (nome, descricao) VALUES
    ('Projetor',         'Projetor multimídia'),
    ('Computador',       'Computador de mesa'),
    ('Quadro branco',    'Quadro branco com marcadores'),
    ('Ar-condicionado',  'Ar-condicionado split'),
    ('Caixa de som',     'Caixa de som com microfone'),
    ('Microscópio',      'Microscópio óptico'),
    ('Kit Arduino',      'Kit de eletrônica com Arduino');

-- SALA_RECURSO (ids seguem a ordem dos INSERTs acima)
INSERT INTO sala_recurso (id_sala, id_recurso, quantidade) VALUES
    (1, 1, 1), (1, 3, 2), (1, 4, 1),
    (2, 1, 1), (2, 3, 1),
    (3, 3, 1), (3, 4, 1),
    (4, 1, 1), (4, 3, 2), (4, 4, 2),
    (5, 3, 1),
    (6, 2, 25), (6, 1, 1), (6, 4, 1),
    (7, 2, 25), (7, 1, 1), (7, 4, 1),
    (8, 2, 20), (8, 4, 1),
    (9, 7, 10), (9, 3, 1),
    (10, 6, 9),  (10, 3, 1),
    (11, 1, 2), (11, 5, 4), (11, 4, 4),
    (12, 1, 1), (12, 5, 2), (12, 4, 2),
    (13, 3, 1);

-- INATIVOS (para mostrar os erros na apresentação)
UPDATE usuario SET ativo = FALSE WHERE matricula = '2026017';  -- Wellington
UPDATE sala    SET ativa = FALSE WHERE codigo    = 'B301';

-- ALGUMAS RESERVAS FUTURAS (usam a function criar_reserva)
SELECT criar_reserva('2026001', 'A101',  tstzrange('2026-12-10 08:00-03', '2026-12-10 10:00-03', '[)'), 30, 'Estudo para a prova de Cálculo');
SELECT criar_reserva('P001',    'LAB01', tstzrange('2026-12-10 14:00-03', '2026-12-10 18:00-03', '[)'), 20, 'Aula de Banco de Dados');
SELECT criar_reserva('2026002', 'AUD01', tstzrange('2026-12-11 09:00-03', '2026-12-11 11:00-03', '[)'), 80, 'Ensaio da apresentação do TCC');
SELECT criar_reserva('P002',    'LAB03', tstzrange('2026-12-11 13:00-03', '2026-12-11 16:00-03', '[)'), 15, 'Prática de configuração de roteadores');
SELECT criar_reserva('2026007', 'LAB02', tstzrange('2026-12-12 10:00-03', '2026-12-12 12:00-03', '[)'), 12, 'Projeto em grupo de Estruturas de Dados');