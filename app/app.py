import os
import psycopg
from datetime import date, datetime, timedelta

# Conecta como app_reservas (nunca como o dono do banco)
conn = psycopg.connect(
    host=os.getenv("DB_HOST", "localhost"),
    dbname=os.getenv("DB_NAME", "reservas"),
    user="app_reservas",
    password=os.getenv("DB_PASSWORD"),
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

def pedir_data(texto):
    """Aceita: 'hoje', 'amanha', '10/12', '10/12/2026' ou '2026-12-10'.
    Devolve um objeto date. Repete a pergunta até digitar algo válido."""
    while True:
        resposta = input(texto).strip().lower()
        hoje = date.today()
        if resposta == "hoje":
            return hoje
        if resposta in ("amanha", "amanhã"):
            return hoje + timedelta(days=1)
        # tenta cada formato conhecido
        for formato in ("%d/%m/%Y", "%Y-%m-%d"):
            try:
                return datetime.strptime(resposta, formato).date()
            except ValueError:
                pass
        # formato curto 'dd/mm' -> assume o ano atual
        try:
            d = datetime.strptime(resposta, "%d/%m").date()
            return d.replace(year=hoje.year)
        except ValueError:
            print("Data inválida. Exemplos: hoje, amanhã, 10/12, 10/12/2026")


def pedir_hora(texto):
    """Aceita: '14' e '14:30'. Devolve um objeto time."""
    while True:
        resposta = input(texto).strip()
        for formato in ("%H:%M", "%H", "%H%M"):
            try:
                return datetime.strptime(resposta, formato).time()
            except ValueError:
                pass
        print("Hora inválida. Exemplos: 14, 14:30")

def ver_agenda():
    sala = input("Código da sala (ex.: A101): ")
    dia = pedir_data("Data (hoje, amanhã, 10/12): ")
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

        print(f"{'Horário':<13} | {'Responsável':<22} | {'Finalidade':<12} | Status")
        print("-" * 65)            
        for inicio, fim, responsavel, finalidade, status in linhas:
            print(f"{inicio:%H:%M} - {fim:%H:%M} | {responsavel:<22} | {finalidade:<12} | {status}")


def criar_reserva():
    usuario = input("Matrícula do usuário: ")
    sala = input("Código da sala: ")
    dia = pedir_data("Data (hoje, amanhã, 10/12): ")
    hora_ini = pedir_hora("Hora de início (ex.: 14 ou 14:30): ")
    hora_fim = pedir_hora("Hora de fim (ex.: 16 ou 16:00): ")
    pessoas = input("Quantidade de pessoas: ")
    finalidade = input("Finalidade: ")

    # junta data + hora num texto no formato que o banco entende
    inicio = f"{dia} {hora_ini}"
    fim = f"{dia} {hora_fim}"
    print(f"Enviando reserva de {inicio} até {fim}...")

    linhas = executar(
        """SELECT criar_reserva(
               %s::varchar, %s::varchar,
               tstzrange(%s::timestamp AT TIME ZONE 'America/Recife',
                         %s::timestamp AT TIME ZONE 'America/Recife', '[)'),
               %s::int, %s::varchar)""",
        (usuario, sala, inicio, fim, pessoas, finalidade),
    )
    if linhas is not None:
        print("\nReserva criada! ID:", linhas[0][0])


def cancelar_reserva():
    reserva = input("ID da reserva: ")
    matricula = input("Sua matrícula: ")
    if executar("SELECT cancelar_reserva(%s::int, %s::varchar)", (reserva, matricula)) is not None:
        print("Reserva cancelada.")


def relatorio():
    while True:
        texto = input("Mês (MM/AAAA, ex.: 12/2026): ").strip()
        try:
            mes = datetime.strptime(texto, "%m/%Y").date()  # vira dia 1 automaticamente
            break
        except ValueError:
            print("Formato inválido. Exemplo: 12/2026")
    linhas = executar(
        """SELECT codigo_sala, nome_sala, dias_usados
           FROM mv_ocupacao_mensal
           WHERE mes = %s
           ORDER BY dias_usados DESC""",
        (mes,),
    )
    if linhas is not None:
        for codigo, nome, dias in linhas:
            print(f"{codigo:<8} | {nome:<25} | {dias:>3} dias usados")


OPCOES = {"1": ver_agenda, "2": criar_reserva, "3": cancelar_reserva, "4": relatorio}

while True:
    print("\n1) Ver agenda  2) Criar reserva  3) Cancelar  4) Relatório mensal  0) Sair")
    escolha = input("> ")
    if escolha == "0":
        break
    OPCOES.get(escolha, lambda: print("Opção inválida"))()

conn.close()