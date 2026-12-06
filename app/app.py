import os
import psycopg

# Conecta como app_reservas (nunca como o dono do banco)
conn = psycopg.connect(
    host=os.getenv("DB_HOST", "localhost"),
    dbname=os.getenv("DB_NAME", "reservas"),
    user="app_reservas",
    password=os.getenv("DB_SENHA"),
    autocommit=True,  # cada comando é uma transação própria
)


def executar(sql, params):
    """Executa a query e devolve as linhas. Se o banco der erro, mostra a mensagem dele."""
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    except psycopg.Error as e:
        print("Erro:", e.diag.message_primary)  # texto do RAISE EXCEPTION
        return None


def ver_agenda():
    sala = input("Código da sala (ex.: A101): ")
    dia = input("Data (AAAA-MM-DD): ")
    linhas = executar(
        """SELECT hora_inicio, hora_fim, responsavel, finalidade, status
           FROM v_agenda_dia
           WHERE codigo_sala = %s AND data = %s::date
           ORDER BY hora_inicio""",
        (sala, dia),
    )
    if linhas is not None:
        if not linhas:
            print("Nenhuma reserva nesse dia.")
        for l in linhas:
            print(l)


def criar_reserva():
    usuario = input("ID do usuário: ")
    sala = input("ID da sala: ")
    inicio = input("Início (AAAA-MM-DD HH:MM): ")
    fim = input("Fim (AAAA-MM-DD HH:MM): ")
    pessoas = input("Quantidade de pessoas: ")
    finalidade = input("Finalidade: ")
    linhas = executar(
        """SELECT criar_reserva(
               %s::int, %s::int,
               tstzrange(%s::timestamp AT TIME ZONE 'America/Recife',
                         %s::timestamp AT TIME ZONE 'America/Recife', '[)'),
               %s::int, %s::varchar)""",
        (usuario, sala, inicio, fim, pessoas, finalidade),
    )
    if linhas is not None:
        print("Reserva criada! ID:", linhas[0][0])


def cancelar_reserva():
    reserva = input("ID da reserva: ")
    usuario = input("Seu ID de usuário: ")
    if executar("SELECT cancelar_reserva(%s::int, %s::int)", (reserva, usuario)) is not None:
        print("Reserva cancelada.")


def relatorio():
    mes = input("Mês (AAAA-MM-01): ")
    linhas = executar(
        """SELECT codigo_sala, nome_sala, dias_usados
           FROM mv_ocupacao_mensal
           WHERE mes = date_trunc('month', %s::date)::date
           ORDER BY dias_usados DESC""",
        (mes,),
    )
    if linhas is not None:
        for l in linhas:
            print(l)


OPCOES = {"1": ver_agenda, "2": criar_reserva, "3": cancelar_reserva, "4": relatorio}

while True:
    print("\n1) Ver agenda  2) Criar reserva  3) Cancelar  4) Relatório mensal  0) Sair")
    escolha = input("> ")
    if escolha == "0":
        break
    OPCOES.get(escolha, lambda: print("Opção inválida"))()

conn.close()