# Organização para modelagem do projeto

## Decisões
- Assumindo que a instituição que vamos usar seja uma faculdade, o banco de dados iria guardar as reservas usadas para aulas das disciplinas, ou só reservas extras? Cada aula seria uma linha?
- 

## Tabelas
Exemplos de tabelas que podem ser usadas, dado pelo professor

- usuario: id_usuario (PK), nome, ocupação (professor, aluno) 
- sala: id_sala (PK), capacidade, 
- reserva: id_reserva (PK), horário e data (tstzrange), id_sala (FK), id_usuario (FK), status (ativa, cancelada, concluida)
- log_reserva: ?
- recurso: ?
- sala_recurso: ?

## Regras

- Uma reserva não pode ser feita se já houver outra reserva ativa, na mesma sala, mesma data e com horários que se sobrepõem (no caso de duas reservas seguidas, é permitido que o término de uma coincida com o começo de outra).
- Limitação na quantidade de reservas que podem ser feitas e a quantidade de horas dessas reservas. Limites podem mudar a depender se o reservista é professor ou aluno (Quantidades a decidir).
- Uma reserva só pode ser feita se ela está marcada para uma data/horário futuro, nunca pro passado, e tem que ser feita com algum tempo de antecedencia (a decidir)
- As reservas só podem ser marcadas dentro do horário de funcionamento da instituição (6h - 20h).
- Apenas o usuário que reservou pode cancelar
- Duração máxima: (?)

## Funcionalidades

1. Listar a agenda de uma sala em um dia (consulta a uma view).  
2. Criar reserva (chama uma function/procedure do banco).  
3. Cancelar reserva (chama uma function/procedure).  
4. Exibir relatório de ocupação por sala no mês (consulta a uma view ou materialized view).