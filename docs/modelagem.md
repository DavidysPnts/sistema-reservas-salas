# Organização para modelagem do projeto

## Decisões
- Assumindo que a instituição que vamos usar seja uma faculdade, o banco de dados iria guardar as reservas usadas para aulas das disciplinas, ou só reservas extras? Cada aula seria uma linha?

   Ideia: uma tabela fixa (já que as disciplinas não se alteram ao longo do período) com as disciplinas, salas, dias e horários. 
 
   disciplinas: id_disciplina(PK), dia_semana(inteiro de 2 a 6, ou então o proprio nome do dia), horário, 
 
   Decisão provisória: Vamos implementar a ideia mais básica por enquanto. Podemos expandir depois se houver tempo sobrando.

- 

## Tabelas
Exemplos de tabelas que podem ser usadas, dado pelo professor

- usuario: id_usuario (PK), nome, ocupação (professor, aluno) 
- sala: id_sala (PK), capacidade, 
- reserva: id_reserva (PK), horário e data (tstzrange), id_sala (FK), id_usuario (FK), status (ativa, cancelada, concluida)
- log_reserva: id_log(PK), id_reserva(FK), operacao, status
- recurso: id_recurso(PK), nome, descricao
- sala_recurso: id_sala(FK), id_recurso(FK), quantidade


## Regras

- Uma reserva não pode ser feita se já houver outra reserva ativa, na mesma sala, mesma data e com horários que se sobrepõem (no caso de duas reservas seguidas, é permitido que o término de uma coincida com o começo de outra).
- Limitação na quantidade de reservas que podem ser feitas e a quantidade de horas dessas reservas. aluno: (Limite reservas ativas = 2), (Limite horas = 2 cada reserva). Professor: (Limite reservas ativas: 5), (Limite horas = 4 cada reserva). 
- Uma reserva só pode ser feita se ela está marcada para uma data/horário futuro, nunca pro passado, e tem que ser feita com algum tempo de antecedencia (1 hora)
- As reservas devem estar limitadas dentro do horário de funcionamento da instituição (6h - 20h).
- Apenas o usuário que reservou pode cancelar
- Duração máxima: 4 horas

## Funcionalidades

1. Listar a agenda de uma sala em um dia (consulta a uma view).  
2. Criar reserva (chama uma function/procedure do banco).  
3. Cancelar reserva (chama uma function/procedure).  
4. Exibir relatório de ocupação por sala no mês (consulta a uma view ou materialized view).