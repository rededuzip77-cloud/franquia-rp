#include <a_samp>
#include <a_mysql>

#define DIALOG_ACCOUNT  1000
#define COLOR_WHITE     0xFFFFFFFF
#define COLOR_GREEN     0x33CC66FF
#define COLOR_RED       0xE74C3CFF
#define COLOR_YELLOW    0xF1C40FFF

#define ACCOUNT_NONE       0
#define ACCOUNT_LOOKUP     1
#define ACCOUNT_REGISTER   2
#define ACCOUNT_LOGIN      3
#define ACCOUNT_CREATING   4
#define ACCOUNT_LOADING    5
#define ACCOUNT_LOGGED_IN  6

// Configure localmente. Nunca publique credenciais reais no GitHub.
#define MYSQL_HOST     "127.0.0.1"
#define MYSQL_USER     "franquia_user"
#define MYSQL_PASS     "change_me"
#define MYSQL_DATABASE "franquia_rp"

new MySQL:g_SQL;
new g_AccountState[MAX_PLAYERS];
new g_Session[MAX_PLAYERS];
new g_AccountID[MAX_PLAYERS];
new g_Level[MAX_PLAYERS];
new g_Experience[MAX_PLAYERS];
new g_Cash[MAX_PLAYERS];
new g_Bank[MAX_PLAYERS];
new g_Job[MAX_PLAYERS];
new g_Organization[MAX_PLAYERS];
new g_AdminLevel[MAX_PLAYERS];
new g_PasswordHash[MAX_PLAYERS][65];
new g_PasswordSalt[MAX_PLAYERS][65];
new g_PlayerName[MAX_PLAYERS][MAX_PLAYER_NAME + 1];

main() {}

public OnGameModeInit()
{
    SetGameModeText("FRANQUIA RP | Base original");
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_OFF);
    UsePlayerPedAnims();
    DisableInteriorEnterExits();
    SetWorldTime(12);
    SetWeather(10);

    g_SQL = mysql_connect(MYSQL_HOST, MYSQL_USER, MYSQL_PASS, MYSQL_DATABASE);
    if (mysql_errno(g_SQL) != 0)
    {
        print("[FRANQUIA RP] ERRO: conexao MySQL falhou. Confira o plugin, o banco e as credenciais.");
        SendRconCommand("exit");
        return 1;
    }

    print("[FRANQUIA RP] Conectado ao MySQL. Base inicial carregada.");
    return 1;
}

public OnGameModeExit()
{
    mysql_close(g_SQL);
    return 1;
}

public OnPlayerConnect(playerid)
{
    // O token impede callbacks atrasados de atenderem uma nova conexão no mesmo slot.
    g_Session[playerid]++;
    g_AccountState[playerid] = ACCOUNT_LOOKUP;
    g_PasswordHash[playerid][0] = '\0';
    g_PasswordSalt[playerid][0] = '\0';
    g_AccountID[playerid] = 0;
    g_Level[playerid] = 1;
    g_Experience[playerid] = 0;
    g_Cash[playerid] = 500;
    g_Bank[playerid] = 0;
    g_Job[playerid] = 0;
    g_Organization[playerid] = 0;
    g_AdminLevel[playerid] = 0;

    GetPlayerName(playerid, g_PlayerName[playerid], MAX_PLAYER_NAME + 1);
    TogglePlayerSpectating(playerid, true);

    new query[160];
    mysql_format(g_SQL, query, sizeof query,
        "SELECT `password_hash`, `password_salt` FROM `accounts` WHERE `name`='%e' LIMIT 1",
        g_PlayerName[playerid]);
    mysql_tquery(g_SQL, query, "OnAccountLookup", "ii", playerid, g_Session[playerid]);
    return 1;
}

forward OnAccountLookup(playerid, session);
public OnAccountLookup(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;

    if (cache_num_rows() > 0)
    {
        cache_get_value_name(0, "password_hash", g_PasswordHash[playerid], sizeof(g_PasswordHash[]));
        cache_get_value_name(0, "password_salt", g_PasswordSalt[playerid], sizeof(g_PasswordSalt[]));
        g_AccountState[playerid] = ACCOUNT_LOGIN;
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Login", "Digite sua senha para entrar:", "Entrar", "Sair");
    }
    else
    {
        // Estado explícito: não inferimos cadastro pelo conteúdo do hash.
        g_AccountState[playerid] = ACCOUNT_REGISTER;
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Cadastro", "Crie uma senha (6 a 64 caracteres):", "Cadastrar", "Sair");
    }
    return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    #pragma unused listitem
    if (dialogid != DIALOG_ACCOUNT) return 0;

    if (!response)
    {
        Kick(playerid);
        return 1;
    }

    if (g_AccountState[playerid] == ACCOUNT_REGISTER)
    {
        new passwordLength = strlen(inputtext);
        if (passwordLength < 6 || passwordLength > 64)
        {
            ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
                "FRANQUIA RP - Cadastro", "A senha deve ter entre 6 e 64 caracteres. Tente novamente:", "Cadastrar", "Sair");
            return 1;
        }

        format(g_PasswordSalt[playerid], sizeof(g_PasswordSalt[]), "%d_%d_%d_%d",
            gettime(), random(1000000), playerid, g_Session[playerid]);
        SHA256_PassHash(inputtext, g_PasswordSalt[playerid], g_PasswordHash[playerid], sizeof(g_PasswordHash[]));

        new query[512];
        mysql_format(g_SQL, query, sizeof query,
            "INSERT INTO `accounts` (`name`,`password_hash`,`password_salt`) VALUES ('%e','%e','%e')",
            g_PlayerName[playerid], g_PasswordHash[playerid], g_PasswordSalt[playerid]);
        g_AccountState[playerid] = ACCOUNT_CREATING;
        mysql_tquery(g_SQL, query, "OnAccountCreated", "ii", playerid, g_Session[playerid]);
        return 1;
    }

    if (g_AccountState[playerid] == ACCOUNT_LOGIN)
    {
        new enteredHash[65];
        SHA256_PassHash(inputtext, g_PasswordSalt[playerid], enteredHash, sizeof(enteredHash));
        if (strcmp(enteredHash, g_PasswordHash[playerid], false) != 0)
        {
            ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
                "FRANQUIA RP - Login", "Senha incorreta. Digite novamente:", "Entrar", "Sair");
            return 1;
        }

        LoadPlayerData(playerid);
        return 1;
    }

    // Ignora respostas repetidas durante consultas/cadastro.
    return 1;
}

forward OnAccountCreated(playerid, session);
public OnAccountCreated(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;

    if (cache_affected_rows() != 1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Nao foi possivel criar a conta. O nome talvez ja esteja registrado; confira o MySQL.");
        Kick(playerid);
        return 1;
    }

    SendClientMessage(playerid, COLOR_GREEN, "Conta criada com sucesso.");
    LoadPlayerData(playerid);
    return 1;
}

stock LoadPlayerData(playerid)
{
    g_AccountState[playerid] = ACCOUNT_LOADING;
    new query[192];
    mysql_format(g_SQL, query, sizeof query,
        "SELECT `id`,`level`,`experience`,`cash`,`bank`,`job`,`organization`,`admin_level` FROM `accounts` WHERE `name`='%e' LIMIT 1",
        g_PlayerName[playerid]);
    mysql_tquery(g_SQL, query, "OnPlayerDataLoaded", "ii", playerid, g_Session[playerid]);
    return 1;
}

forward OnPlayerDataLoaded(playerid, session);
public OnPlayerDataLoaded(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;
    if (cache_num_rows() == 0)
    {
        SendClientMessage(playerid, COLOR_RED, "Erro ao carregar seus dados. Tente entrar novamente.");
        Kick(playerid);
        return 1;
    }

    cache_get_value_name_int(0, "id", g_AccountID[playerid]);
    cache_get_value_name_int(0, "level", g_Level[playerid]);
    cache_get_value_name_int(0, "experience", g_Experience[playerid]);
    cache_get_value_name_int(0, "cash", g_Cash[playerid]);
    cache_get_value_name_int(0, "bank", g_Bank[playerid]);
    cache_get_value_name_int(0, "job", g_Job[playerid]);
    cache_get_value_name_int(0, "organization", g_Organization[playerid]);
    cache_get_value_name_int(0, "admin_level", g_AdminLevel[playerid]);

    g_AccountState[playerid] = ACCOUNT_LOGGED_IN;
    TogglePlayerSpectating(playerid, false);
    SetSpawnInfo(playerid, 0, 0, 1481.0, -1771.0, 18.8, 0.0, 0, 0, 0, 0, 0, 0);
    SpawnPlayer(playerid);
    SendClientMessage(playerid, COLOR_WHITE, "Bem-vindo ao FRANQUIA RP! Use /ajuda para ver os comandos base.");
    return 1;
}

stock SavePlayerData(playerid)
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN) return 0;

    new query[256];
    mysql_format(g_SQL, query, sizeof query,
        "UPDATE `accounts` SET `level`=%d,`experience`=%d,`cash`=%d,`bank`=%d,`job`=%d,`organization`=%d,`admin_level`=%d WHERE `id`=%d",
        g_Level[playerid], g_Experience[playerid], g_Cash[playerid], g_Bank[playerid],
        g_Job[playerid], g_Organization[playerid], g_AdminLevel[playerid], g_AccountID[playerid]);
    mysql_tquery(g_SQL, query);
    return 1;
}

stock SpawnAuthenticatedPlayer(playerid)
{
    #pragma unused playerid
    // Mantido apenas para compatibilidade; o spawn ocorre após OnPlayerDataLoaded.
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN) return 0;
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    ResetPlayerMoney(playerid);
    GivePlayerMoney(playerid, g_Cash[playerid]);
    return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN)
        return SendClientMessage(playerid, COLOR_RED, "Entre na sua conta antes de usar comandos."), 1;

    if (!strcmp(cmdtext, "/ajuda", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW, "FRANQUIA RP | Comandos base: /saldo, /trabalhar. Mais sistemas serao adicionados.");
        return 1;
    }
    if (!strcmp(cmdtext, "/saldo", true))
    {
        new message[96];
        format(message, sizeof message, "Dinheiro: $%d | Banco: $%d | Nivel: %d | EXP: %d", g_Cash[playerid], g_Bank[playerid], g_Level[playerid], g_Experience[playerid]);
        SendClientMessage(playerid, COLOR_WHITE, message);
        return 1;
    }
    if (!strcmp(cmdtext, "/trabalhar", true))
    {
        if (gettime() - GetPVarInt(playerid, "last_work") < 60)
            return SendClientMessage(playerid, COLOR_RED, "Voce precisa esperar 60 segundos entre trabalhos."), 1;
        SetPVarInt(playerid, "last_work", gettime());
        g_Cash[playerid] += 100;
        g_Experience[playerid] += 1;
        GivePlayerMoney(playerid, 100);
        SavePlayerData(playerid);
        SendClientMessage(playerid, COLOR_GREEN, "Trabalho inicial concluido: recebeu $100 e 1 EXP. Sistema demonstrativo.");
        return 1;
    }
    return 0;
}

public OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    SavePlayerData(playerid);
    // Invalida callbacks assíncronos pendentes para este slot.
    g_Session[playerid]++;
    g_AccountState[playerid] = ACCOUNT_NONE;
    g_PasswordHash[playerid][0] = '\0';
    g_PasswordSalt[playerid][0] = '\0';
    g_PlayerName[playerid][0] = '\0';
    return 1;
}
