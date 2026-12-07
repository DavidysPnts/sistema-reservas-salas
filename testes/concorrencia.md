# Teste de Concorrência — Duas Sessões Simultâneas

Objetivo: demonstrar que dois usuários não conseguem reservar a mesma sala no mesmo horário, mesmo executando transações simultâneas.

## Roteiro (2 terminais com `psql`)

Conecte dois terminais ao banco `reservas` como `app_reservas`:

```bash
psql -h localhost -U app_reservas -d reservas
```

### Passo 1 — Terminal 1 (Sessão A) inicia transação e reserva
```sql
BEGIN;
SELECT criar_reserva(
    '2026001',
    'A101',
    '[2026-12-20 14:00-03, 2026-12-20 16:00-03)'::tstzrange,
    10,
    'Teste concorrencia A'
);
-- Ainda NÃO execute COMMIT
```

### Passo 2 — Terminal 2 (Sessão B) tenta reservar o mesmo horário
```sql
BEGIN;
SELECT criar_reserva(
    'P001',
    'A101',
    '[2026-12-20 14:30-03, 2026-12-20 15:30-03)'::tstzrange,
    10,
    'Teste concorrencia B'
);
```
> **O que acontece:** A Sessão B fica **aguardando (bloqueada)** pelo PostgreSQL, pois o índice GiST da constraint `sem_conflito` mantém um lock sobre o intervalo enquanto a transação da Sessão A não termina.

### Passo 3 — Terminal 1 (Sessão A) confirma a transação
```sql
COMMIT;
```

## Resultado Observado

Assim que a Sessão A executa `COMMIT;`, a Sessão B é desbloqueada e **falha imediatamente** com erro de conflito de horário (`sem_conflito` / `RAISE EXCEPTION`), impedindo a dupla reserva:

```text
ERROR:  Conflito de horário: a sala já possui reserva ativa neste período.
```

Na Sessão B, basta encerrar com `ROLLBACK;`.
