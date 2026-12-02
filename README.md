# Sistema de Reserva de Salas e Laboratórios

## Pré-requisitos
- PostgreSQL 14+ (com postgresql-contrib)
- psql no PATH

## Setup
1. Crie o banco: `createdb -U postgres reservas`
2. Copie `.env.example` para `.env` e preencha seus valores
3. Teste a conexão: `psql -h localhost -U postgres -d reservas`

## Estrutura
- db/ : scripts SQL (esquema, triggers, functions)
- app/ : aplicação CLI
- consultas/ : consultas analíticas
- testes/ : testes e roteiros
- docs/ : DER, normalização, decisões