set -e

BANCO=reservas

for arquivo in db/*.sql; do
    echo ">> Executando $arquivo"
    psql -d "$BANCO" -v ON_ERROR_STOP=1 -q -f "$arquivo"
done

echo "Banco criado."